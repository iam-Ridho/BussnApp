"""Endpoint laporan otomatis (PRD Modul D, 5.3): laba rugi, arus kas, neraca, tren."""

from datetime import UTC, date, datetime
from decimal import Decimal
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Request
from pydantic import BaseModel
from sqlalchemy import text

from app.core.copy import DISCLAIMER_RENTANG, DISCLAIMER_SKOR
from app.core.db import tenant_session
from app.core.deps import get_current_business_id, get_current_user_id
from app.core.errors import AppError
from app.rule_engine import reports as engine
from app.rule_engine.money import round_places
from app.services.audit import audit
from app.services.evaluation import ensure_evaluation
from app.services.rule_data import load_engine_input

router = APIRouter(prefix="/reports", tags=["reports"])

MAX_PERIOD_DAYS = 731


def _check_period(start: date, end: date) -> None:
    if start > end:
        raise AppError(
            422,
            "VALIDATION_ERROR",
            "Tanggal mulai tidak boleh setelah tanggal akhir.",
            {"from": "harus <= to"},
        )
    if (end - start).days + 1 > MAX_PERIOD_DAYS:
        raise AppError(
            422,
            "VALIDATION_ERROR",
            "Periode laporan maksimal 2 tahun.",
            {"to": "periode terlalu panjang"},
        )


class ProfitLossOut(BaseModel):
    period_start: date
    period_end: date
    hari_data: int
    omzet: int
    hpp: int
    hpp_method: str
    hpp_label: str
    laba_kotor: int
    opex_by_category: dict[str, int]
    opex_total: int
    laba_operasional: int
    gm: Decimal | None
    nm: Decimal | None


class CashFlowOut(BaseModel):
    period_start: date
    period_end: date
    kas_masuk: int
    kas_keluar: int
    arus_bersih: int
    saldo_akhir: int
    burn_bulanan: int
    runway_bulan: Decimal | None  # null = tak terhingga


class AssetsOut(BaseModel):
    kas: int
    stok: int
    tetap: int
    total: int


class BalanceSheetOut(BaseModel):
    as_of: date
    aset: AssetsOut
    utang: int
    modal: int


class TrendPointOut(BaseModel):
    date: date
    omzet: int
    pengeluaran: int
    margin: Decimal | None


class TrendsOut(BaseModel):
    range: str
    granularity: str
    start: date
    end: date
    series: list[TrendPointOut]


@router.get("/profit-loss", response_model=ProfitLossOut)
async def profit_loss(
    bid: Annotated[UUID, Depends(get_current_business_id)],
    from_: Annotated[date, Query(alias="from")],
    to: date,
) -> ProfitLossOut:
    _check_period(from_, to)
    async with tenant_session(bid) as s:
        data = await load_engine_input(s, bid, as_of=to)
    totals = data.ledger.totals(from_, to)
    pl = engine.profit_loss(totals)
    return ProfitLossOut(
        period_start=from_,
        period_end=to,
        hari_data=totals.hari_data,
        omzet=pl.omzet,
        hpp=pl.hpp,
        hpp_method=pl.hpp_method,
        hpp_label=pl.hpp_label,
        laba_kotor=pl.laba_kotor,
        opex_by_category=pl.opex_by_category,
        opex_total=pl.opex_total,
        laba_operasional=pl.laba_operasional,
        gm=pl.gm,
        nm=pl.nm,
    )


@router.get("/cash-flow", response_model=CashFlowOut)
async def cash_flow(
    bid: Annotated[UUID, Depends(get_current_business_id)],
    from_: Annotated[date, Query(alias="from")],
    to: date,
) -> CashFlowOut:
    _check_period(from_, to)
    async with tenant_session(bid) as s:
        data = await load_engine_input(s, bid, as_of=to)
    cf = engine.cash_flow(data.ledger, from_, to, data.profile.opening_cash)
    return CashFlowOut(
        period_start=from_,
        period_end=to,
        kas_masuk=cf.kas_masuk,
        kas_keluar=cf.kas_keluar,
        arus_bersih=cf.arus_bersih,
        saldo_akhir=cf.saldo_akhir,
        burn_bulanan=cf.burn_bulanan,
        runway_bulan=round_places(cf.runway_bulan, 1) if cf.runway_bulan is not None else None,
    )


@router.get("/balance-sheet", response_model=BalanceSheetOut)
async def balance_sheet(
    bid: Annotated[UUID, Depends(get_current_business_id)],
    as_of: date | None = None,
) -> BalanceSheetOut:
    async with tenant_session(bid) as s:
        data = await load_engine_input(s, bid, as_of=as_of)
    cumulative = data.ledger.totals(None, data.as_of)
    bs = engine.balance_sheet(
        data.profile.opening_cash,
        data.profile.setup_assets,
        data.profile.setup_debt_remaining,
        data.profile.stock_value,
        cumulative,
    )
    return BalanceSheetOut(
        as_of=data.as_of,
        aset=AssetsOut(kas=bs.kas, stok=bs.stok, tetap=bs.tetap, total=bs.aset),
        utang=bs.utang,
        modal=bs.modal,
    )


@router.get("/trends", response_model=TrendsOut)
async def trends(
    bid: Annotated[UUID, Depends(get_current_business_id)],
    range: Annotated[str, Query(pattern="^(30d|3m|6m|1y)$")] = "30d",  # noqa: A002
) -> TrendsOut:
    async with tenant_session(bid) as s:
        data = await load_engine_input(s, bid)
    tr = engine.trends(data.ledger, range, data.as_of)
    return TrendsOut(
        range=range,
        granularity=tr.granularity,
        start=tr.start,
        end=tr.end,
        series=[
            TrendPointOut(
                date=p.date,
                omzet=p.omzet,
                pengeluaran=p.pengeluaran,
                margin=round_places(p.margin, 4) if p.margin is not None else None,
            )
            for p in tr.series
        ],
    )


# --------------------------------------------------------------------------- Bank Pack (F-05)

BANK_PACK_NOTES = (
    DISCLAIMER_SKOR,
    "Data berasal dari pencatatan pemilik usaha dan belum diaudit.",
    DISCLAIMER_RENTANG,
)


class BankProfileOut(BaseModel):
    nama_usaha: str | None
    jenis_usaha: str
    lama_usaha_bulan: int
    jumlah_karyawan: int
    nib_status: str
    rekening_terpisah: bool


class BankScoreOut(BaseModel):
    as_of: date
    score: int
    category: str
    is_provisional: bool
    confidence_label: str
    hari_data: int


class BankIndicatorOut(BaseModel):
    code: str
    name: str
    score: int | None
    available: bool


class BankPackOut(BaseModel):
    generated_at: datetime
    period_start: date
    period_end: date
    data_version: int
    profil: BankProfileOut
    skor: BankScoreOut
    indikator: list[BankIndicatorOut]
    laba_rugi: ProfitLossOut
    arus_kas: CashFlowOut
    neraca: BalanceSheetOut
    tren: TrendsOut
    asumsi: list[str]
    catatan: list[str]


@router.get("/bank-pack", response_model=BankPackOut)
async def bank_pack(
    request: Request,
    bid: Annotated[UUID, Depends(get_current_business_id)],
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    from_: Annotated[date, Query(alias="from")],
    to: date,
) -> BankPackOut:
    """Seluruh data untuk PDF siap-bank; PDF dirakit di aplikasi (Flutter). Semua angka dari
    Rule Engine yang sama dengan layar laporan, sehingga PDF dan layar tidak bisa berbeda."""
    _check_period(from_, to)
    await audit(
        "bank_pack.read",
        user_id=user_id,
        business_id=bid,
        request=request,
        meta={"from": str(from_), "to": str(to)},
    )
    diag = await ensure_evaluation(bid)
    async with tenant_session(bid) as s:
        data = await load_engine_input(s, bid, as_of=to)
        biz = (
            await s.execute(
                text(
                    "SELECT name, jenis_usaha, lama_usaha_bulan, jumlah_karyawan, nib_status, "
                    "rekening_terpisah FROM businesses"
                )
            )
        ).one()
    totals = data.ledger.totals(from_, to)
    pl = engine.profit_loss(totals)
    cf = engine.cash_flow(data.ledger, from_, to, data.profile.opening_cash)
    cumulative = data.ledger.totals(None, to)
    bs = engine.balance_sheet(
        data.profile.opening_cash,
        data.profile.setup_assets,
        data.profile.setup_debt_remaining,
        data.profile.stock_value,
        cumulative,
    )
    tr = engine.trends(data.ledger, "6m", to)
    return BankPackOut(
        generated_at=datetime.now(UTC),
        period_start=from_,
        period_end=to,
        data_version=data.data_version,
        profil=BankProfileOut(
            nama_usaha=biz.name,
            jenis_usaha=biz.jenis_usaha,
            lama_usaha_bulan=biz.lama_usaha_bulan,
            jumlah_karyawan=biz.jumlah_karyawan,
            nib_status=biz.nib_status,
            rekening_terpisah=biz.rekening_terpisah,
        ),
        skor=BankScoreOut(
            as_of=diag.as_of,
            score=diag.score,
            category=diag.category,
            is_provisional=diag.is_provisional,
            confidence_label=diag.confidence.label,
            hari_data=diag.hari_data,
        ),
        indikator=[
            BankIndicatorOut(code=i.code, name=i.name, score=i.score, available=i.available)
            for i in diag.indicators
        ],
        laba_rugi=ProfitLossOut(
            period_start=from_,
            period_end=to,
            hari_data=totals.hari_data,
            omzet=pl.omzet,
            hpp=pl.hpp,
            hpp_method=pl.hpp_method,
            hpp_label=pl.hpp_label,
            laba_kotor=pl.laba_kotor,
            opex_by_category=pl.opex_by_category,
            opex_total=pl.opex_total,
            laba_operasional=pl.laba_operasional,
            gm=pl.gm,
            nm=pl.nm,
        ),
        arus_kas=CashFlowOut(
            period_start=from_,
            period_end=to,
            kas_masuk=cf.kas_masuk,
            kas_keluar=cf.kas_keluar,
            arus_bersih=cf.arus_bersih,
            saldo_akhir=cf.saldo_akhir,
            burn_bulanan=cf.burn_bulanan,
            runway_bulan=round_places(cf.runway_bulan, 1) if cf.runway_bulan is not None else None,
        ),
        neraca=BalanceSheetOut(
            as_of=to,
            aset=AssetsOut(kas=bs.kas, stok=bs.stok, tetap=bs.tetap, total=bs.aset),
            utang=bs.utang,
            modal=bs.modal,
        ),
        tren=TrendsOut(
            range="6m",
            granularity=tr.granularity,
            start=tr.start,
            end=tr.end,
            series=[
                TrendPointOut(
                    date=p.date,
                    omzet=p.omzet,
                    pengeluaran=p.pengeluaran,
                    margin=round_places(p.margin, 4) if p.margin is not None else None,
                )
                for p in tr.series
            ],
        ),
        asumsi=[
            f"HPP: {pl.hpp_label}.",
            "Runway = saldo kas dibagi rata-rata pengeluaran bulanan 30 hari terakhir.",
            "Neraca sederhana tanpa penyusutan; nilai stok memakai harga beli terakhir.",
            f"Skor dihitung per {diag.as_of.isoformat()} dari {diag.hari_data} hari data.",
        ],
        catatan=list(BANK_PACK_NOTES),
    )
