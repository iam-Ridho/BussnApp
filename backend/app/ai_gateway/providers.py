"""Antarmuka penyedia AI teks (PRD 4.1): satu metode `generate`, model dapat diganti tanpa
mengubah UI atau aturan skor. Adaptor OpenAI dan Gemini BELUM dipasang; `get_provider` mengembalikan
None untuk keduanya sehingga Gateway memakai template tetap, bukan gagal."""

from dataclasses import dataclass
from typing import Any, Protocol

from app.ai_gateway.templates import (
    action_plan_template,
    consult_template,
    growth_plan_template,
    narrative_template,
)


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


def get_provider(name: str) -> AIProvider | None:
    if name == "mock":
        return MockProvider()
    return None
