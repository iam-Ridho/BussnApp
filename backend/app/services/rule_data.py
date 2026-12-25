"""Jembatan database -> Rule Engine: membaca data usaha lalu membentuk `Ledger` dan profil.

Semua pembacaan terjadi di dalam satu `tenant_session` milik pemanggil (RLS aktif). Modul ini
sengaja hanya MEMBACA; seluruh rumus ada di app/rule_engine (murni, tanpa database).
"""

from collections import defaultdict
from dataclasses import dataclass
from datetime import date, datetime
from decimal import Decimal
from uuid import UUID
from zoneinfo import ZoneInfo

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError
from app.rule_engine.money import ZERO, rupiah
from app.rule_engine.scoring import DEFAULT_WEIGHTS, INDICATOR_ORDER, BusinessProfile, ScoringConfig
from app.rule_engine.windows import DayRecord, Ledger

DEFAULT_TIMEZONE = "Asia/Makassar"


@dataclass(frozen=True)
class EngineInput:
    ledger: Ledger
    profile: BusinessProfile
    config: ScoringConfig
    config_version: int
    data_version: int
    timezone: str
    as_of: date


def business_today(tz_name: str | None) -> date:
    try:
        tz = ZoneInfo(tz_name or DEFAULT_TIMEZONE)
    except Exception:  # zona waktu tidak dikenal -> default
        tz = ZoneInfo(DEFAULT_TIMEZONE)
    return datetime.now(tz).date()


def _dec(value: object) -> Decimal:
    return Decimal(str(value)) if value is not None else ZERO


async def load_scoring_config(s: AsyncSession) -> tuple[ScoringConfig, int]:
    rows = (await s.execute(text("SELECT key, value, version FROM scoring_config"))).all()
    weights = dict(DEFAULT_WEIGHTS)
    enabled = dict.fromkeys(INDICATOR_ORDER, True)
    version = 0
    for r in rows:
        version = max(version, r.version)
        if r.key == "weights":
            weights.update({k: _dec(v) for k, v in r.value.items() if k in weights})
        elif r.key == "enabled":
            enabled.update({k: bool(v) for k, v in r.value.items() if k in enabled})
    return ScoringConfig(weights=weights, enabled=enabled), version


async def load_engine_input(s: AsyncSession, bid: UUID, as_of: date | None = None) -> EngineInput:
    # data_version dibaca PERTAMA: bila ada penulisan di tengah pembacaan, label versi paling
    # buruk lebih lama dari datanya, dan penulisan itu sendiri menaikkan versi sehingga hasil
    # berikutnya dihitung ulang.
    biz = (
        await s.execute(
            text(
                "SELECT data_version, timezone, nib_status, rekening_terpisah, setup_complete "
                "FROM businesses WHERE id = :bid"
            ),
            {"bid": bid},
        )
    ).first()
    if biz is None:
        raise AppError(404, "BUSINESS_NOT_FOUND", "Profil usaha belum diisi.")
    day_limit = as_of or business_today(biz.timezone)

    opening = (
        await s.execute(
            text("SELECT coalesce(sum(opening_balance), 0) FROM accounts WHERE is_business")
        )
    ).scalar_one()
    assets = (
        await s.execute(text("SELECT coalesce(sum(value), 0) FROM setup_assets"))
    ).scalar_one()
    debt = (
        await s.execute(
            text(
                "SELECT coalesce(sum(remaining), 0) AS rem, "
                "coalesce(sum(monthly_installment), 0) AS cic "
                "FROM setup_debts WHERE active"
            )
        )
    ).one()

    params = {"as_of": day_limit}
    day_rows = (
        await s.execute(
            text(
                "SELECT t.occurred_on AS day, count(*) AS tx_count, "
                " count(*) FILTER (WHERE t.tag IN ('usaha', 'pribadi') "
                "   AND (t.type <> 'expense' OR t.category_code IS NOT NULL)) AS classified, "
                " coalesce(sum(t.amount) FILTER (WHERE t.tag = 'usaha' AND t.type = 'sale'), 0)"
                "   AS sale, "
                " coalesce(sum(t.amount) FILTER (WHERE t.tag = 'usaha' "
                "   AND t.type = 'capital_in'), 0) AS capital_in, "
                " coalesce(sum(t.amount) FILTER (WHERE t.tag = 'usaha' "
                "   AND t.type = 'expense'), 0) AS expense, "
                " coalesce(sum(t.amount) FILTER (WHERE t.tag = 'usaha' "
                "   AND t.type = 'asset_purchase'), 0) AS asset_purchase, "
                " coalesce(sum(t.amount) FILTER (WHERE t.tag = 'usaha' "
                "   AND t.type = 'debt_payment'), 0) AS debt_payment, "
                " coalesce(sum(t.amount) FILTER (WHERE a.is_business "
                "   AND t.type = 'expense'), 0) AS acct_expense, "
                " coalesce(sum(t.amount) FILTER (WHERE a.is_business AND t.type = 'expense' "
                "   AND t.tag = 'pribadi'), 0) AS acct_expense_pribadi "
                "FROM transactions t JOIN accounts a ON a.id = t.account_id "
                "WHERE t.deleted_at IS NULL AND t.occurred_on <= :as_of "
                "GROUP BY t.occurred_on ORDER BY t.occurred_on"
            ),
            params,
        )
    ).all()
    cat_rows = (
        await s.execute(
            text(
                "SELECT occurred_on AS day, coalesce(category_code, 'lainnya') AS cat, "
                "sum(amount) AS total FROM transactions "
                "WHERE deleted_at IS NULL AND tag = 'usaha' AND type = 'expense' "
                "AND occurred_on <= :as_of GROUP BY occurred_on, 2"
            ),
            params,
        )
    ).all()
    catalog_rows = (
        await s.execute(
            text(
                "SELECT t.occurred_on AS day, sum(ti.subtotal) AS cs, "
                " sum(ti.qty * ti.hpp_snapshot) AS ch, sum(ti.qty) AS cu, "
                " sum(ti.qty * (ti.unit_price - ti.hpp_snapshot)) AS cm "
                "FROM transaction_items ti JOIN transactions t ON t.id = ti.transaction_id "
                "WHERE t.deleted_at IS NULL AND t.tag = 'usaha' AND t.type = 'sale' "
                "AND ti.product_id IS NOT NULL AND ti.hpp_snapshot IS NOT NULL "
                "AND t.occurred_on <= :as_of GROUP BY t.occurred_on"
            ),
            params,
        )
    ).all()
    source_rows = (
        await s.execute(
            text(
                "SELECT source, sum(amount) AS total FROM transactions "
                "WHERE deleted_at IS NULL AND tag = 'usaha' AND occurred_on <= :as_of "
                "GROUP BY source"
            ),
            params,
        )
    ).all()
    stock_value = (
        await s.execute(
            text(
                "SELECT coalesce(sum(greatest(q.qty, 0) * im.last_unit_price), 0) "
                "FROM item_master im JOIN ("
                "  SELECT item_master_id, sum(delta) AS qty FROM stock_movements "
                "  WHERE occurred_on <= :as_of GROUP BY item_master_id"
                ") q ON q.item_master_id = im.id"
            ),
            params,
        )
    ).scalar_one()
    config, config_version = await load_scoring_config(s)

    by_cat: dict[date, dict[str, int]] = defaultdict(dict)
    for r in cat_rows:
        by_cat[r.day][r.cat] = int(r.total)
    catalog = {r.day: r for r in catalog_rows}

    records: list[DayRecord] = []
    for r in day_rows:
        c = catalog.get(r.day)
        records.append(
            DayRecord(
                day=r.day,
                tx_count=int(r.tx_count),
                classified_count=int(r.classified),
                sale=int(r.sale),
                capital_in=int(r.capital_in),
                expense=int(r.expense),
                asset_purchase=int(r.asset_purchase),
                debt_payment=int(r.debt_payment),
                expense_by_category=by_cat.get(r.day, {}),
                catalog_sales=int(c.cs) if c else 0,
                catalog_hpp=_dec(c.ch) if c else ZERO,
                catalog_units=_dec(c.cu) if c else ZERO,
                catalog_margin=_dec(c.cm) if c else ZERO,
                acct_expense=int(r.acct_expense),
                acct_expense_pribadi=int(r.acct_expense_pribadi),
            )
        )

    ledger = Ledger(
        records=tuple(records),
        source_values={r.source: int(r.total) for r in source_rows},
    )
    profile = BusinessProfile(
        nib_punya=biz.nib_status == "punya",
        rekening_terpisah=bool(biz.rekening_terpisah),
        setup_lengkap=bool(biz.setup_complete),
        opening_cash=int(opening),
        setup_assets=int(assets),
        setup_debt_remaining=int(debt.rem),
        cicilan_bulanan=int(debt.cic),
        stock_value=rupiah(_dec(stock_value)),
    )
    return EngineInput(
        ledger=ledger,
        profile=profile,
        config=config,
        config_version=config_version,
        data_version=int(biz.data_version),
        timezone=biz.timezone or DEFAULT_TIMEZONE,
        as_of=day_limit,
    )
