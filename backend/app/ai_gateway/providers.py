"""Antarmuka penyedia AI teks (PRD 4.1): satu metode `generate`, model dapat diganti tanpa
mengubah UI atau aturan skor. Mendukung 'mock', 'openai', dan 'gemini'."""

import json
from dataclasses import dataclass
from typing import Any, Protocol

import httpx

from app.ai_gateway.templates import (
    action_plan_template,
    consult_template,
    growth_plan_template,
    narrative_template,
)
from app.core.config import get_settings


class ProviderError(Exception):
    """Penyedia gagal (jaringan, 5xx, kuota)."""


@dataclass(frozen=True)
class ProviderResult:
    output: Any  # JSON hasil parse (dict) atau teks mentah bila penyedia tidak patuh
    tokens_in: int = 0
    tokens_out: int = 0
    cost_micro_usd: int = 0


class AIProvider(Protocol):
    name: str
    model: str

    async def generate(
        self,
        task: str,
        payload: dict[str, Any],
        system_prompt: str,
        *,
        repair: dict[str, Any] | None = None,
    ) -> ProviderResult: ...


_OUTPUT_FORMAT_HINTS: dict[str, dict[str, Any]] = {
    "narrative": {
        "narrative": "string (maks 120 kata)",
        "highlights": [{"text": "string", "fact_refs": ["kunci_fakta"]}],
        "caveat": "string",
    },
    "action_plan": {
        "cards": [
            {
                "problem_id": "string",
                "title": "string (maks 60 karakter)",
                "why": "string",
                "steps": ["string (1-3 langkah)"],
                "fact_refs": ["kunci_fakta"],
            }
        ]
    },
    "consult": {
        "scope": "in_scope | out_of_scope",
        "answer": "string",
        "fact_refs": ["kunci_fakta (wajib non-kosong jika in_scope)"],
        "refusal_reason": "null jika in_scope, string jika out_of_scope",
    },
    "growth_plan": {
        "ringkasan": "string",
        "stages": [
            {
                "tahap": 1,
                "minggu": "string",
                "tujuan": "string",
                "indikator_keberhasilan": "string",
                "aktivitas": ["string"],
                "fact_refs": ["kunci_fakta"],
            }
        ],
        "caveat": "string (wajib menyebut perkiraan)",
    },
}


def _build_user_content(
    task: str,
    payload: dict[str, Any],
    repair: dict[str, Any] | None,
) -> str:
    body: dict[str, Any] = {
        "task": task,
        "input": payload,
        "expected_output_format": _OUTPUT_FORMAT_HINTS.get(task),
    }
    if repair is not None:
        body["repair"] = repair
    return json.dumps(body, ensure_ascii=False)


def _parse_json_output(raw_text: str) -> Any:
    cleaned = raw_text.strip()
    if cleaned.startswith("```"):
        cleaned = cleaned.strip("`")
        if cleaned.startswith("json"):
            cleaned = cleaned[4:].strip()
    try:
        return json.loads(cleaned)
    except json.JSONDecodeError:
        return raw_text


class MockProvider:
    """Penyedia deterministik untuk pengembangan dan CI: merakit keluaran dari template."""

    name = "mock"
    model = "mock-1"

    async def generate(
        self,
        task: str,
        payload: dict[str, Any],
        system_prompt: str,
        *,
        repair: dict[str, Any] | None = None,
    ) -> ProviderResult:
        builders = {
            "narrative": narrative_template,
            "action_plan": action_plan_template,
            "consult": consult_template,
            "growth_plan": growth_plan_template,
        }
        if task not in builders:
            raise ProviderError(f"mock belum mendukung tugas {task}")
        return ProviderResult(builders[task](payload))


class OpenAIProvider:
    """Adaptor OpenAI Chat Completions (JSON mode)."""

    name = "openai"

    def __init__(self, api_key: str, model: str = "gpt-4o-mini") -> None:
        self._api_key = api_key
        self.model = model

    async def generate(
        self,
        task: str,
        payload: dict[str, Any],
        system_prompt: str,
        *,
        repair: dict[str, Any] | None = None,
    ) -> ProviderResult:
        req_body = {
            "model": self.model,
            "response_format": {"type": "json_object"},
            "max_tokens": 600,
            "temperature": 0.2,
            "messages": [
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": _build_user_content(task, payload, repair)},
            ],
        }
        try:
            async with httpx.AsyncClient(timeout=15.0) as client:
                res = await client.post(
                    "https://api.openai.com/v1/chat/completions",
                    headers={"Authorization": f"Bearer {self._api_key}"},
                    json=req_body,
                )
        except httpx.HTTPError as exc:
            raise ProviderError(f"OpenAI network error: {exc}") from exc

        if res.status_code >= 400:
            raise ProviderError(f"OpenAI HTTP {res.status_code}")

        data = res.json()
        raw_text = data["choices"][0]["message"]["content"]
        usage = data.get("usage") or {}
        tokens_in = int(usage.get("prompt_tokens", 0))
        tokens_out = int(usage.get("completion_tokens", 0))
        return ProviderResult(
            output=_parse_json_output(raw_text),
            tokens_in=tokens_in,
            tokens_out=tokens_out,
        )


class GeminiProvider:
    """Adaptor Google Gemini generateContent (JSON mode)."""

    name = "gemini"

    def __init__(self, api_key: str, model: str = "gemini-2.5-flash") -> None:
        self._api_key = api_key
        self.model = model

    async def generate(
        self,
        task: str,
        payload: dict[str, Any],
        system_prompt: str,
        *,
        repair: dict[str, Any] | None = None,
    ) -> ProviderResult:
        url = (
            f"https://generativelanguage.googleapis.com/v1beta/models/"
            f"{self.model}:generateContent?key={self._api_key}"
        )
        gen_config: dict[str, Any] = {
            "responseMimeType": "application/json",
            "maxOutputTokens": 1024,
            "temperature": 0.2,
        }
        if "2.5" in self.model:
            gen_config["thinkingConfig"] = {"thinkingBudget": 0}
        req_body = {
            "systemInstruction": {"parts": [{"text": system_prompt}]},
            "contents": [
                {"role": "user", "parts": [{"text": _build_user_content(task, payload, repair)}]}
            ],
            "generationConfig": gen_config,
        }
        try:
            async with httpx.AsyncClient(timeout=15.0) as client:
                res = await client.post(url, json=req_body)
        except httpx.HTTPError as exc:
            raise ProviderError(f"Gemini network error: {exc}") from exc

        if res.status_code >= 400:
            raise ProviderError(f"Gemini HTTP {res.status_code}")

        data = res.json()
        raw_text = data["candidates"][0]["content"]["parts"][0]["text"]
        usage = data.get("usageMetadata") or {}
        tokens_in = int(usage.get("promptTokenCount", 0))
        tokens_out = int(usage.get("candidatesTokenCount", 0))
        return ProviderResult(
            output=_parse_json_output(raw_text),
            tokens_in=tokens_in,
            tokens_out=tokens_out,
        )


def get_provider(name: str) -> AIProvider | None:
    if name == "mock":
        return MockProvider()
    settings = get_settings()
    if name == "openai" and settings.openai_api_key:
        return OpenAIProvider(settings.openai_api_key, settings.openai_model)
    if name == "gemini" and settings.gemini_api_key:
        return GeminiProvider(settings.gemini_api_key, settings.gemini_model)
    return None
