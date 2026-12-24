"""Unit test Tahap 2: HPP/margin, duplikat struk, parser CSV bank, dan flag OCR."""

from datetime import date
from decimal import Decimal
from uuid import uuid4

import pytest

from app.ai_gateway.ocr import (
    OcrFieldNum,
    OcrFieldStr,
    OcrImageQuality,
    OcrItemOut,
    OcrModelMeta,
    OcrReceiptOut,
    compute_ocr_flags,
)
from app.core.errors import AppError
from app.rule_engine.hpp import RecipeLineInput, compute_product_margin
from app.services.ledger import (
    classify_receipt_duplicate,
    compute_image_phash,
    normalize_name,
    parse_bank_csv,
    trigram_similarity,
)


def test_hpp_dan_margin_produk():
    res = compute_product_margin(
        price=20000,
        kemasan_cost=1000,
        recipe_lines=[
            RecipeLineInput(qty_per_unit=Decimal("0.5"), last_unit_price=18000),  # 9000
            RecipeLineInput(qty_per_unit=Decimal("2"), last_unit_price=2500),  # 5000
        ],
    )
    assert res.hpp == 15000
    assert res.margin_rp == 5000
    assert res.margin_pct == Decimal("25.00")
    assert res.low_margin is False

    low = compute_product_margin(price=10000, kemasan_cost=1500, recipe_lines=[
        RecipeLineInput(qty_per_unit=Decimal("1"), last_unit_price=7000)
    ])
    assert low.hpp == 8500
    assert low.margin_pct == Decimal("15.00")
    assert low.low_margin is True


def test_normalisasi_dan_trigram():
    assert normalize_name("Toko Sumber Rejeki 500gr") == "sumber rejeki"
    assert trigram_similarity("sumber rejeki", "sumber rejeki") == 1.0
    assert trigram_similarity("sumber rejeki", "sumber rezeki") > 0.6


def test_klasifikasi_duplikat_struk():
    existing_id = uuid4()
    phash = compute_image_phash(b"gambar-struk-1")
    candidates = [
        {
            "id": existing_id,
            "image_phash": phash,
            "merchant_norm": "sumber rejeki",
            "receipt_date": date(2026, 11, 5),
            "total": 50000,
        }
    ]
    # Phash sama -> hard duplicate
    lvl, sim_id = classify_receipt_duplicate("lain", date(2026, 11, 1), 1000, phash, candidates)
    assert lvl == "hard"
    assert sim_id == existing_id

    # Nama mirip + total sama + selisih 1 hari -> soft duplicate
    other_phash = compute_image_phash(b"gambar-berbeda-sekali") ^ ((1 << 20) - 1)
    lvl2, sim_id2 = classify_receipt_duplicate(
        "sumber rejeki", date(2026, 11, 6), 50000, other_phash, candidates
    )
    assert lvl2 == "soft"
    assert sim_id2 == existing_id


def test_parse_bank_csv_semicolon_dan_kolom_hilang():
    csv_ok = (
        b"Tanggal;Keterangan;Debit;Kredit\n"
        b"2026-11-05;QRIS Penjualan Kopi;0;150.000\n"
        b"2026-11-06;Beli Susu;50000;0\n"
    )
    rows = parse_bank_csv(csv_ok)
    assert len(rows) == 2
    assert rows[0].direction == "kredit"
    assert rows[0].amount == 150000
    assert rows[1].direction == "debit"
    assert rows[1].amount == 50000

    csv_bad = b"Tanggal,Keterangan,Nominal\n2026-11-05,Tes,1000\n"
    with pytest.raises(AppError) as exc:
        parse_bank_csv(csv_bad)
    assert exc.value.code == "MISSING_CSV_COLUMNS"


def test_ocr_flags_kuning_dan_total_mismatch():
    ocr = OcrReceiptOut(
        request_id="req-1",
        merchant=OcrFieldStr(value="Toko A", confidence=0.75),  # < 0.80 -> kuning
        date=OcrFieldStr(value="2026-11-05", confidence=0.95),
        items=[
            OcrItemOut(
                name=OcrFieldStr(value="Gula", confidence=0.90),
                qty=OcrFieldNum(value=2, confidence=0.90),
                unit_price=OcrFieldNum(value=15000, confidence=0.70),  # < 0.80 -> kuning
                subtotal=OcrFieldNum(value=30000, confidence=0.90),
            )
        ],
        total=OcrFieldNum(value=35000, confidence=0.95),  # selisih > 1% -> mismatch
        image_quality=OcrImageQuality(),
        model=OcrModelMeta(provider="mock", latency_ms=10),
    )
    yellow, mismatch = compute_ocr_flags(ocr)
    assert "merchant" in yellow
    assert "items[0].unit_price" in yellow
    assert mismatch is True
