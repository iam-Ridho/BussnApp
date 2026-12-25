"""Adaptor OCR Struk (PRD 4.3 Tugas 1, B1-01, B1-02)."""

import asyncio
import base64
import json
import time
from datetime import date
from uuid import uuid4

import httpx
from pydantic import BaseModel, Field

from app.core.config import get_settings

OCR_TIMEOUT_SECONDS = 6.0
YELLOW_CONFIDENCE_THRESHOLD = 0.80

_OCR_PROMPT = (
    "Ekstrak data struk belanja Indonesia menjadi JSON dengan format: "
    "{merchant: {value, confidence}, date: {value (YYYY-MM-DD), confidence}, "
    "items: [{name: {value, confidence}, qty: {value, confidence}, "
    "unit_price: {value, confidence}, subtotal: {value, confidence}, "
    "suggested_category (salah satu dari bahan_baku, kemasan, tenaga_kerja, sewa, "
    "utilitas, transport, pemasaran, perawatan_alat, administrasi_pajak, lainnya), "
    "category_confidence}], total: {value, confidence}, "
    "image_quality: {readable, blur_score}}."
)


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


def _to_ocr_receipt(raw: dict[str, object], provider: str, latency_ms: int) -> OcrReceiptOut:
    raw["request_id"] = str(uuid4())
    raw["model"] = {"provider": provider, "latency_ms": latency_ms}
    return OcrReceiptOut.model_validate(raw)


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


async def _openai_extract(image_bytes: bytes, api_key: str, model: str) -> OcrReceiptOut:
    t0 = time.perf_counter()
    b64 = base64.b64encode(image_bytes).decode("ascii")
    req_body = {
        "model": model,
        "response_format": {"type": "json_object"},
        "max_tokens": 800,
        "messages": [
            {
                "role": "user",
                "content": [
                    {"type": "text", "text": _OCR_PROMPT},
                    {"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{b64}"}},
                ],
            }
        ],
    }
    async with httpx.AsyncClient(timeout=OCR_TIMEOUT_SECONDS) as client:
        res = await client.post(
            "https://api.openai.com/v1/chat/completions",
            headers={"Authorization": f"Bearer {api_key}"},
            json=req_body,
        )
    res.raise_for_status()
    raw = json.loads(res.json()["choices"][0]["message"]["content"])
    latency_ms = max(1, int((time.perf_counter() - t0) * 1000))
    return _to_ocr_receipt(raw, "openai", latency_ms)


async def _gemini_extract(image_bytes: bytes, api_key: str, model: str) -> OcrReceiptOut:
    t0 = time.perf_counter()
    b64 = base64.b64encode(image_bytes).decode("ascii")
    url = (
        f"https://generativelanguage.googleapis.com/v1beta/models/"
        f"{model}:generateContent?key={api_key}"
    )
    req_body = {
        "contents": [
            {
                "parts": [
                    {"text": _OCR_PROMPT},
                    {"inline_data": {"mime_type": "image/jpeg", "data": b64}},
                ]
            }
        ],
        "generationConfig": {"responseMimeType": "application/json", "maxOutputTokens": 800},
    }
    async with httpx.AsyncClient(timeout=OCR_TIMEOUT_SECONDS) as client:
        res = await client.post(url, json=req_body)
    res.raise_for_status()
    raw = json.loads(res.json()["candidates"][0]["content"]["parts"][0]["text"])
    latency_ms = max(1, int((time.perf_counter() - t0) * 1000))
    return _to_ocr_receipt(raw, "gemini", latency_ms)


async def extract_receipt(image_bytes: bytes, provider: str = "mock") -> OcrReceiptOut:
    """Ekstrak data struk dengan batas timeout 6 detik."""
    settings = get_settings()
    if provider == "openai" and settings.openai_api_key:
        return await asyncio.wait_for(
            _openai_extract(image_bytes, settings.openai_api_key, settings.openai_model),
            timeout=OCR_TIMEOUT_SECONDS,
        )
    if provider == "gemini" and settings.gemini_api_key:
        return await asyncio.wait_for(
            _gemini_extract(image_bytes, settings.gemini_api_key, settings.gemini_model),
            timeout=OCR_TIMEOUT_SECONDS,
        )
    return await asyncio.wait_for(_mock_extract(image_bytes), timeout=OCR_TIMEOUT_SECONDS)
