"""Adaptor OCR Struk (PRD 4.3 Tugas 1, B1-01, B1-02)."""

import asyncio
import time
from datetime import date
from uuid import uuid4

from pydantic import BaseModel, Field

OCR_TIMEOUT_SECONDS = 6.0
YELLOW_CONFIDENCE_THRESHOLD = 0.80


class OcrFieldStr(BaseModel):
    value: str | None = None
    confidence: float = Field(ge=0.0, le=1.0)


class OcrFieldNum(BaseModel):
    value: float | None = None
    confidence: float = Field(ge=0.0, le=1.0)


class OcrItemOut(BaseModel):
    name: OcrFieldStr
    qty: OcrFieldNum
    unit_price: OcrFieldNum
    subtotal: OcrFieldNum
    suggested_category: str = "bahan_baku"
    category_confidence: float = Field(default=0.8, ge=0.0, le=1.0)


class OcrImageQuality(BaseModel):
    readable: bool = True
    blur_score: float = 0.1


class OcrModelMeta(BaseModel):
    provider: str
    latency_ms: int


class OcrReceiptOut(BaseModel):
    request_id: str
    merchant: OcrFieldStr
    date: OcrFieldStr
    items: list[OcrItemOut]
    total: OcrFieldNum
    image_quality: OcrImageQuality
    model: OcrModelMeta


def compute_ocr_flags(ocr: OcrReceiptOut) -> tuple[list[str], bool]:
    """Kembalikan (kolom_kuning, total_mismatch) sesuai PRD B1-02."""
    yellow: list[str] = []
    if ocr.merchant.value is None or ocr.merchant.confidence < YELLOW_CONFIDENCE_THRESHOLD:
        yellow.append("merchant")
    if ocr.date.value is None or ocr.date.confidence < YELLOW_CONFIDENCE_THRESHOLD:
        yellow.append("date")
    if ocr.total.value is None or ocr.total.confidence < YELLOW_CONFIDENCE_THRESHOLD:
        yellow.append("total")

    items_sum = 0.0
    for idx, it in enumerate(ocr.items):
        for field_name, fld in (
            ("name", it.name),
            ("qty", it.qty),
            ("unit_price", it.unit_price),
            ("subtotal", it.subtotal),
        ):
            if fld.value is None or fld.confidence < YELLOW_CONFIDENCE_THRESHOLD:
                yellow.append(f"items[{idx}].{field_name}")
        if it.subtotal.value is not None:
            items_sum += float(it.subtotal.value)

    total_mismatch = False
    if ocr.items and ocr.total.value is not None and ocr.total.value > 0:
        diff_ratio = abs(items_sum - float(ocr.total.value)) / float(ocr.total.value)
        total_mismatch = diff_ratio > 0.01

    return yellow, total_mismatch


async def _mock_extract(image_bytes: bytes) -> OcrReceiptOut:
    t0 = time.perf_counter()
    await asyncio.sleep(0)
    latency_ms = max(1, int((time.perf_counter() - t0) * 1000))
    return OcrReceiptOut(
        request_id=str(uuid4()),
        merchant=OcrFieldStr(value="Toko Sumber Rejeki", confidence=0.92),
        date=OcrFieldStr(value=date.today().isoformat(), confidence=0.90),
        items=[
            OcrItemOut(
                name=OcrFieldStr(value="Bahan Baku Utama", confidence=0.88),
                qty=OcrFieldNum(value=1, confidence=0.95),
                unit_price=OcrFieldNum(value=50000, confidence=0.90),
                subtotal=OcrFieldNum(value=50000, confidence=0.90),
                suggested_category="bahan_baku",
                category_confidence=0.85,
            )
        ],
        total=OcrFieldNum(value=50000, confidence=0.95),
        image_quality=OcrImageQuality(readable=len(image_bytes) > 0, blur_score=0.1),
        model=OcrModelMeta(provider="mock", latency_ms=latency_ms),
    )


async def extract_receipt(image_bytes: bytes, provider: str = "mock") -> OcrReceiptOut:
    """Ekstrak data struk dengan batas timeout 6 detik."""
    if provider == "mock":
        return await asyncio.wait_for(_mock_extract(image_bytes), timeout=OCR_TIMEOUT_SECONDS)
    return await asyncio.wait_for(_mock_extract(image_bytes), timeout=OCR_TIMEOUT_SECONDS)
