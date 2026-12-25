"""Helper domain untuk normalisasi, deteksi duplikat, parsing CSV bank, agregat, dan streak."""

import csv
import hashlib
import io
import json
import re
from dataclasses import dataclass
from datetime import date, timedelta
from uuid import UUID

from sqlalchemy import text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError

_COMMON_WORDS = {
    "toko",
    "warung",
    "kedai",
    "tbk",
    "pt",
    "cv",
    "ud",
    "mini",
    "mart",
    "pcs",
    "gr",
    "kg",
}
_NON_ALNUM_RE = re.compile(r"[^a-z0-9\s]+")
_SIZE_TOKEN_RE = re.compile(r"\b\d+(?:[.,]\d+)?\s*(?:ml|l|gr|g|kg|pcs|pack|dus|box|botol|bh)?\b")
_WS_RE = re.compile(r"\s+")

MAX_CSV_BYTES = 5 * 1024 * 1024
MAX_CSV_ROWS = 5000


def normalize_name(value: str) -> str:
    """Normalisasi nama toko/item: huruf kecil, buang angka ukuran dan kata umum (PRD 3.9)."""
    s = value.lower()
    s = _NON_ALNUM_RE.sub(" ", s)
    s = _SIZE_TOKEN_RE.sub(" ", s)
    tokens = [t for t in _WS_RE.sub(" ", s).strip().split(" ") if t and t not in _COMMON_WORDS]
    return " ".join(tokens)


def trigram_similarity(a: str, b: str) -> float:
    """Kemiripan trigram ala pg_trgm (0.0 .. 1.0)."""
    if not a or not b:
        return 0.0
    if a == b:
        return 1.0
    pad_a = f"  {a} "
    pad_b = f"  {b} "
    tg_a = {pad_a[i : i + 3] for i in range(len(pad_a) - 2)}
    tg_b = {pad_b[i : i + 3] for i in range(len(pad_b) - 2)}
    union = tg_a | tg_b
    if not union:
        return 0.0
    return len(tg_a & tg_b) / len(union)


def compute_image_phash(image_bytes: bytes) -> int:
    """Hash 63-bit deterministik (signed bigint Postgres) untuk deteksi duplikat gambar."""
    digest = hashlib.blake2b(image_bytes, digest_size=8).digest()
    return int.from_bytes(digest, "big", signed=False) & ((1 << 63) - 1)


def hamming_distance(a: int, b: int) -> int:
    return (a ^ b).bit_count()


def classify_receipt_duplicate(
    merchant_norm: str,
    receipt_date: date | None,
    total: int | None,
    image_phash: int,
    candidates: list[dict[str, object]],
) -> tuple[str, UUID | None]:
    """Klasifikasi duplikat struk: ('none' | 'soft' | 'hard', similar_receipt_id)."""
    soft_match: UUID | None = None
    for cand in candidates:
        cand_id = cand["id"]
        assert isinstance(cand_id, UUID)
        cand_phash = cand.get("image_phash")
        if isinstance(cand_phash, int) and hamming_distance(image_phash, cand_phash) <= 6:
            return "hard", cand_id

        cand_merchant = str(cand.get("merchant_norm") or "")
        cand_date = cand.get("receipt_date")
        cand_total = cand.get("total")
        sim = trigram_similarity(merchant_norm, cand_merchant)
        if sim >= 0.85 and total is not None and cand_total == total:
            if receipt_date is not None and isinstance(cand_date, date):
                diff_days = abs((receipt_date - cand_date).days)
                if diff_days == 0:
                    return "hard", cand_id
                if diff_days <= 1 and soft_match is None:
                    soft_match = cand_id

    if soft_match is not None:
        return "soft", soft_match
    return "none", None


@dataclass(frozen=True)
class ParsedCsvRow:
    row_hash: str
    occurred_on: date
    description: str
    direction: str
    amount: int


def _parse_amount_int(raw: str) -> int:
    cleaned = raw.strip().replace("Rp", "").replace("rp", "").replace(" ", "")
    if not cleaned:
        return 0
    # Tangani format Indonesia 10.000,00 atau 10000
    if "," in cleaned and "." in cleaned:
        cleaned = cleaned.replace(".", "").split(",", 1)[0]
    elif "," in cleaned:
        parts = cleaned.split(",")
        cleaned = parts[0] if len(parts[1]) <= 2 else cleaned.replace(",", "")
    else:
        cleaned = cleaned.replace(".", "")
    try:
        val = int(cleaned)
    except ValueError:
        return 0
    return max(0, val)


def _find_column(headers: list[str], aliases: set[str]) -> int | None:
    for idx, h in enumerate(headers):
        if h.strip().lower() in aliases:
            return idx
    return None


def parse_bank_csv(raw_bytes: bytes) -> list[ParsedCsvRow]:
    """Parse mutasi bank CSV (UTF-8, <= 5 MB, <= 5000 baris, pemisah ',' atau ';')."""
    if len(raw_bytes) > MAX_CSV_BYTES:
        raise AppError(422, "CSV_TOO_LARGE", "Ukuran file CSV maksimal 5 MB.")
    try:
        text_data = raw_bytes.decode("utf-8-sig")
    except UnicodeDecodeError as exc:
        raise AppError(
            422, "INVALID_ENCODING", "File CSV harus menggunakan encoding UTF-8."
        ) from exc

    lines = [ln for ln in text_data.splitlines() if ln.strip()]
    if not lines:
        raise AppError(422, "EMPTY_CSV", "File CSV kosong.")

    delimiter = ";" if lines[0].count(";") > lines[0].count(",") else ","
    reader = csv.reader(io.StringIO("\n".join(lines)), delimiter=delimiter)
    headers = next(reader, [])

    idx_date = _find_column(headers, {"tanggal", "date", "tgl"})
    idx_desc = _find_column(headers, {"deskripsi", "description", "keterangan", "uraian"})
    idx_debit = _find_column(headers, {"debit", "keluar", "db"})
    idx_credit = _find_column(headers, {"kredit", "credit", "masuk", "cr"})

    missing = []
    if idx_date is None:
        missing.append("tanggal")
    if idx_desc is None:
        missing.append("deskripsi")
    if idx_debit is None:
        missing.append("debit")
    if idx_credit is None:
        missing.append("kredit")
    if missing:
        raise AppError(
            422,
            "MISSING_CSV_COLUMNS",
            f"Kolom wajib tidak ditemukan: {', '.join(missing)}.",
            {"missing_columns": ", ".join(missing)},
        )

    assert idx_date is not None and idx_desc is not None
    assert idx_debit is not None and idx_credit is not None

    rows: list[ParsedCsvRow] = []
    for line_no, cols in enumerate(reader, start=2):
        if len(rows) >= MAX_CSV_ROWS:
            raise AppError(422, "CSV_TOO_MANY_ROWS", "Jumlah baris CSV maksimal 5.000 baris.")
        if len(cols) <= max(idx_date, idx_desc, idx_debit, idx_credit):
            continue
        raw_date = cols[idx_date].strip()
        try:
            occurred_on = date.fromisoformat(raw_date[:10])
        except ValueError as exc:
            raise AppError(
                422,
                "INVALID_CSV_DATE",
                f"Format tanggal tidak valid pada baris {line_no} (gunakan YYYY-MM-DD).",
            ) from exc

        desc = cols[idx_desc].strip()
        debit_amt = _parse_amount_int(cols[idx_debit])
        credit_amt = _parse_amount_int(cols[idx_credit])
        if debit_amt > 0:
            direction, amount = "debit", debit_amt
        elif credit_amt > 0:
            direction, amount = "kredit", credit_amt
        else:
            continue

        norm_desc = normalize_name(desc)
        hash_input = f"{occurred_on.isoformat()}|{amount}|{direction}|{norm_desc}"
        row_hash = hashlib.sha256(hash_input.encode("utf-8")).hexdigest()
        rows.append(
            ParsedCsvRow(
                row_hash=row_hash,
                occurred_on=occurred_on,
                description=desc,
                direction=direction,
                amount=amount,
            )
        )
    return rows


def is_idempotency_violation(exc: IntegrityError) -> bool:
    """True bila INSERT gagal karena (business_id, client_uuid) sudah ada."""
    return getattr(exc.orig, "sqlstate", None) == "23505" and "transactions_idempotency_uq" in str(
        exc.orig
    )


async def insert_or_none(s: AsyncSession, stmt, params):  # type: ignore[no-untyped-def]
    """Jalankan INSERT ... RETURNING di dalam SAVEPOINT.

    Mengembalikan None bila client_uuid sudah ada. Pola lama (SELECT lalu INSERT) gagal dengan
    error 500 ketika dua permintaan dengan client_uuid sama datang bersamaan, padahal itulah
    kasus yang paling sering terjadi pada klien offline yang mengulang kiriman.
    """
    try:
        async with s.begin_nested():
            return (await s.execute(stmt, params)).one()
    except IntegrityError as exc:
        if is_idempotency_violation(exc):
            return None
        raise


async def bump_data_version(s: AsyncSession, bid: UUID) -> int:
    version = (
        await s.execute(
            text(
                "UPDATE businesses SET data_version = data_version + 1 "
                "WHERE id = :bid RETURNING data_version"
            ),
            {"bid": bid},
        )
    ).scalar_one()
    from app.services.jobs import schedule_recompute  # impor lokal: hindari siklus

    await schedule_recompute(bid)  # no-op bila BACKGROUND_JOBS=false
    return version


async def touch_streak(s: AsyncSession, bid: UUID, log_date: date) -> None:
    row = (
        await s.execute(
            text("SELECT current, longest, last_logged_on FROM streaks WHERE business_id = :bid"),
            {"bid": bid},
        )
    ).first()
    if row is None:
        await s.execute(
            text(
                "INSERT INTO streaks (business_id, current, longest, last_logged_on) "
                "VALUES (:bid, 1, 1, :d)"
            ),
            {"bid": bid, "d": log_date},
        )
        return

    last_d: date | None = row.last_logged_on
    if last_d is not None and log_date <= last_d:
        return
    new_current = row.current + 1 if last_d == log_date - timedelta(days=1) else 1
    new_longest = max(row.longest, new_current)
    await s.execute(
        text(
            "UPDATE streaks SET current = :c, longest = :l, last_logged_on = :d "
            "WHERE business_id = :bid"
        ),
        {"c": new_current, "l": new_longest, "d": log_date, "bid": bid},
    )


async def apply_tx_to_daily_aggregate(
    s: AsyncSession,
    bid: UUID,
    day: date,
    tx_type: str,
    category_code: str | None,
    amount: int,
    tag: str,
    sign: int = 1,
) -> None:
    """Perbarui daily_aggregates secara inkremental (sign=1 tambah, sign=-1 kurangi).

    Ditulis sebagai SATU `INSERT ... ON CONFLICT DO UPDATE` yang menambah nilai di dalam
    database. Versi lama membaca baris lalu menulis hasil hitungan di Python, sehingga dua
    transaksi bersamaan pada hari yang sama saling menimpa (lost update): 10 penjualan
    bersamaan hanya tercatat 1 di agregat.
    """
    d_sales = d_in = d_out = 0
    d_cat: dict[str, int] = {}
    if tag == "usaha":
        delta = amount * sign
        if tx_type == "sale":
            d_sales = d_in = delta
        elif tx_type == "capital_in":
            d_in = delta
        elif tx_type == "expense":
            d_out = delta
            if category_code:
                d_cat[category_code] = delta
        elif tx_type in ("asset_purchase", "debt_payment"):
            d_out = delta

    await s.execute(
        text(
            "INSERT INTO daily_aggregates "
            "(business_id, day, sales, expense_by_category, cash_in, cash_out, tx_count) "
            "VALUES (:bid, :day, GREATEST(0, :ds), "
            "        jsonb_add_ints('{}'::jsonb, CAST(:cat AS jsonb)), "
            "        GREATEST(0, :di), GREATEST(0, :do), GREATEST(0, :dc)) "
            "ON CONFLICT (business_id, day) DO UPDATE SET "
            " sales = GREATEST(0, daily_aggregates.sales + :ds), "
            " expense_by_category = jsonb_add_ints("
            "   daily_aggregates.expense_by_category, CAST(:cat AS jsonb)), "
            " cash_in = GREATEST(0, daily_aggregates.cash_in + :di), "
            " cash_out = GREATEST(0, daily_aggregates.cash_out + :do), "
            " tx_count = GREATEST(0, daily_aggregates.tx_count + :dc)"
        ),
        {
            "bid": bid,
            "day": day,
            "ds": d_sales,
            "cat": json.dumps(d_cat),
            "di": d_in,
            "do": d_out,
            "dc": sign,
        },
    )
