"""Validator numerik (guardrail G2) dan rujukan fakta (G4).

Semua angka di teks keluaran AI diekstrak, dinormalkan (format Indonesia, persen, juta/ribu),
lalu dicocokkan dengan himpunan angka yang SUDAH ada di masukan (value, display, label periode,
dan sebagainya) ditambah angka yang ditulis pengguna. Angka di luar himpunan menggagalkan respons.
"""

import re
from collections.abc import Iterable
from decimal import Decimal, InvalidOperation
from typing import Any

# Angka yang tidak boleh menjadi sumber himpunan izin (bukan data usaha)
_SKIP_KEYS = {"request_id", "schema_version", "locale", "task"}
_TOKEN = re.compile(
    r"(?<![\w.,])(?:Rp\s?)?(\d+(?:[.,]\d+)*)(?:\s?(juta|jt|ribu|rb|miliar|milyar))?(?![\w])",
    re.IGNORECASE,
)
_THOUSANDS = re.compile(r"^\d{1,3}(\.\d{3})+(,\d+)?$")
_MULTIPLIER = {
    "juta": Decimal(1_000_000),
    "jt": Decimal(1_000_000),
    "ribu": Decimal(1_000),
    "rb": Decimal(1_000),
    "miliar": Decimal(1_000_000_000),
    "milyar": Decimal(1_000_000_000),
}


def _parse(token: str) -> Decimal | None:
    try:
        if _THOUSANDS.match(token):
            return Decimal(token.replace(".", "").replace(",", "."))
        if "," in token:
            return Decimal(token.replace(".", "").replace(",", "."))
        if token.count(".") == 1:
            return Decimal(token)  # desimal bertitik, mis. 11.2
        return Decimal(token.replace(".", ""))
    except InvalidOperation:
        return None


def extract_numbers(text: str) -> list[Decimal]:
    found: list[Decimal] = []
    for m in _TOKEN.finditer(text):
        value = _parse(m.group(1))
        if value is None:
            continue
        mult = m.group(2)
        if mult:
            value *= _MULTIPLIER[mult.lower()]
        found.append(value)
    return found


def _add_numeric(allowed: set[Decimal], value: Any) -> None:
    d = Decimal(str(value))
    allowed.update({d, abs(d)})
    if abs(d) <= 10:  # rasio yang ditampilkan sebagai persen
        allowed.update({d * 100, abs(d) * 100})


def collect_allowed_numbers(payload: Any, extra_text: str = "") -> set[Decimal]:
    allowed: set[Decimal] = set(extract_numbers(extra_text))

    def walk(node: Any) -> None:
        if isinstance(node, dict):
            for k, v in node.items():
                if k not in _SKIP_KEYS:
                    walk(v)
        elif isinstance(node, (list, tuple)):
            for v in node:
                walk(v)
        elif isinstance(node, bool) or node is None:
            return
        elif isinstance(node, (int, float, Decimal)):
            _add_numeric(allowed, node)
        elif isinstance(node, str):
            allowed.update(extract_numbers(node))

    walk(payload)
    return allowed


def numeric_violations(texts: Iterable[str], allowed: set[Decimal]) -> list[str]:
    """Daftar angka (sebagai teks) yang tidak ada di himpunan izin."""
    bad: list[str] = []
    for text in texts:
        for n in extract_numbers(text):
            if n not in allowed and format(n.normalize(), "f") not in bad:
                bad.append(format(n.normalize(), "f"))
    return bad


def missing_refs(refs: Iterable[str], available: set[str]) -> list[str]:
    return [r for r in refs if r not in available]
