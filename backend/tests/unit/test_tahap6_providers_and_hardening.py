"""Unit test Tahap 6: adaptor OpenAI/Gemini, parsing JSON output, dan OCR fallback."""

from unittest.mock import AsyncMock, patch

import httpx
import pytest

from app.ai_gateway.ocr import extract_receipt
from app.ai_gateway.providers import (
    GeminiProvider,
    OpenAIProvider,
    ProviderError,
    _parse_json_output,
)


def test_parse_json_output_membersihkan_markdown_fence():
    raw = '```json\n{"narrative": "Omzet naik.", "highlights": ["Bagus"]}\n```'
    parsed = _parse_json_output(raw)
    assert isinstance(parsed, dict)
    assert parsed["narrative"] == "Omzet naik."


async def test_openai_provider_sukses_dan_gagal_http():
    ok_resp = httpx.Response(
        200,
        json={
            "choices": [{"message": {"content": '{"narrative": "Tes", "highlights": ["A"]}'}}],
            "usage": {"prompt_tokens": 10, "completion_tokens": 20},
        },
        request=httpx.Request("POST", "https://api.openai.com/v1/chat/completions"),
    )
    with patch("httpx.AsyncClient.post", new=AsyncMock(return_value=ok_resp)):
        prov = OpenAIProvider("sk-test", "gpt-4o-mini")
        res = await prov.generate("narrative", {"omzet": 1000}, "sys")
        assert res.output["narrative"] == "Tes"
        assert res.tokens_in == 10
        assert res.tokens_out == 20

    err_resp = httpx.Response(
        500,
        request=httpx.Request("POST", "https://api.openai.com/v1/chat/completions"),
    )
    with (
        patch("httpx.AsyncClient.post", new=AsyncMock(return_value=err_resp)),
        pytest.raises(ProviderError),
    ):
        await OpenAIProvider("sk-test").generate("narrative", {}, "sys")


async def test_gemini_provider_sukses():
    ok_resp = httpx.Response(
        200,
        json={
            "candidates": [
                {"content": {"parts": [{"text": '{"narrative": "Stabil", "highlights": ["B"]}'}]}}
            ],
            "usageMetadata": {"promptTokenCount": 12, "candidatesTokenCount": 18},
        },
        request=httpx.Request("POST", "https://generativelanguage.googleapis.com"),
    )
    with patch("httpx.AsyncClient.post", new=AsyncMock(return_value=ok_resp)):
        prov = GeminiProvider("gem-key", "gemini-2.5-flash")
        res = await prov.generate("narrative", {"omzet": 5000}, "sys")
        assert res.output["narrative"] == "Stabil"
        assert res.tokens_in == 12
        assert res.tokens_out == 18


async def test_extract_receipt_tanpa_key_fallback_ke_mock():
    res = await extract_receipt(b"jpeg-bytes", provider="openai")
    assert res.model.provider == "mock"
    assert res.total.value == 50000
