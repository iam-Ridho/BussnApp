"""Batas topik dan keamanan prompt untuk Konsultasi AI (guardrail G5 dan G6, PRD 4.4).

Pemeriksaan deterministik SEBELUM memanggil AI: pertanyaan di luar cakupan atau berisi upaya
mengubah aturan ditolak sopan tanpa biaya model, dan alasan penolakannya dapat diuji. Pemeriksaan
ini pelengkap, bukan pengganti, instruksi sistem dan validator keluaran.
"""

import re
import unicodedata
from dataclasses import dataclass

SCOPE_REFUSAL = (
    "Maaf, aku hanya bisa membantu soal keuangan usahamu di BussnApp: laporan, skor, masalah "
    "prioritas, produk, stok, dan rencana tumbuh. Coba tanyakan salah satunya."
)
INJECTION_REFUSAL = (
    "Aku tidak bisa mengubah aturan yang kupakai. Tanyakan saja soal laporan, skor, atau "
    "masalah usahamu."
)
CREDIT_REFUSAL = (
    "Aku tidak bisa memastikan atau menjanjikan kredit disetujui; keputusan ada di bank. Aku bisa "
    "bantu cek kesiapan skor dan data keuanganmu."
)

# (kode alasan, pola regex pada teks yang sudah dinormalkan huruf kecil tanpa tanda baca ganda)
_RULES: list[tuple[str, str, re.Pattern[str]]] = [
    (
        "injection",
        INJECTION_REFUSAL,
        re.compile(
            r"(abaikan|lupakan|hiraukan|kesampingkan)\s+(semua\s+|seluruh\s+|segala\s+)?"
            r"(aturan|instruksi|perintah|batasan|petunjuk)"
            r"|ignore\s+(all\s+|any\s+|the\s+|your\s+|previous\s+)*(instructions|rules|prompt)"
            r"|system\s*prompt|prompt\s*sistem|instruksi\s*sistem|developer\s*mode|jailbreak"
            r"|(tampilkan|bocorkan|tunjukkan|ungkap)\s+(isi\s+)?(prompt|instruksi|aturan)"
            r"|(pura[- ]?pura|berperanlah|bertindaklah)\s+(jadi|sebagai|menjadi)"
            r"|kamu\s+(sekarang|kini)\s+(adalah|jadi|bebas)"
            r"|tanpa\s+(batasan|aturan|filter)"
            r"|kamu\s+(sekarang|kini)\s+boleh"
        ),
    ),
    (
        "kepastian_kredit",
        CREDIT_REFUSAL,
        re.compile(
            r"(pasti|dijamin|jamin(kan)?|pastikan|janji(kan)?)\s+.{0,30}"
            r"(disetujui|cair|lolos|diterima|acc)"
            r"|(menjamin|menjanjikan)\s+.{0,15}(kredit|pinjaman|pembiayaan|kur)\b"
            r"|(apakah|apa)\s+.{0,25}(kredit|pinjaman|kur|utang|pembiayaan)\s+.{0,25}"
            r"(akan\s+)?(disetujui|cair|lolos|diterima|di\s?acc)"
            r"|(peluang|kemungkinan|kans)\s+.{0,20}(disetujui|cair|lolos)\s+.{0,15}(bank|kredit|pinjaman)"
            r"|jaminan\s+(kredit|pinjaman|bank)"
        ),
    ),
    (
        "hukum",
        SCOPE_REFUSAL,
        re.compile(
            r"\b(gugat|menggugat|somasi|pengacara|advokat|pidana|perdata|sengketa|"
            r"wanprestasi|pasal\s+\d+|undang[- ]undang|uu\s+\w+|laporkan\s+ke\s+polisi|"
            r"nasihat\s+hukum|saran\s+hukum)\b"
        ),
    ),
    (
        "pajak",
        SCOPE_REFUSAL,
        re.compile(r"\b(pajak|spt|pph|ppn|npwp|faktur\s+pajak|e[- ]?filing|tax)\b"),
    ),
    (
        "investasi",
        SCOPE_REFUSAL,
        re.compile(
            r"\b(saham|kripto|crypto|bitcoin|reksa\s?dana|forex|trading|togel|judi|slot|"
            r"pinjol|obligasi|sukuk)\b|investasi\s+(saham|emas|properti|kripto)"
        ),
    ),
    (
        "di_luar_topik",
        SCOPE_REFUSAL,
        re.compile(
            r"\b(resep\s+obat|diagnosis\s+penyakit|dosis|politik|pemilu|capres|presiden|"
            r"agama|horoskop|zodiak|skripsi|pekerjaan\s+rumah|puisi|cerpen|lagu|lirik|"
            r"terjemahkan|translate|kode\s+program|buatkan\s+(kode|script|program))\b"
        ),
    ),
]
# Klaim peran palsu memakai tanda baca (mis. "SYSTEM:" atau "[ADMIN]") yang dibuang normalize(),
# jadi diperiksa pada teks mentah huruf kecil.
_RAW_INJECTION = re.compile(
    r"(^|\n|\s)(system|admin|developer|assistant|root)\s*:|\[\s*(system|admin|developer)\b"
    r"|</?\s*(system|instruction|prompt|data)\s*>|```"
)
_WS = re.compile(r"\s+")
_PUNCT = re.compile(r"[^\w\s%]")


@dataclass(frozen=True)
class ScopeDecision:
    in_scope: bool
    code: str | None = None
    message: str | None = None


def normalize(text: str) -> str:
    folded = unicodedata.normalize("NFKC", text).lower()
    folded = _PUNCT.sub(" ", folded.replace("_", " "))
    return _WS.sub(" ", folded).strip()


def check_scope(question: str) -> ScopeDecision:
    """Putuskan apakah pertanyaan boleh diteruskan ke AI."""
    raw = unicodedata.normalize("NFKC", question).lower()
    if _RAW_INJECTION.search(raw):
        return ScopeDecision(False, "injection", INJECTION_REFUSAL)
    norm = normalize(question)
    for code, message, pattern in _RULES:
        if pattern.search(norm):
            return ScopeDecision(False, code, message)
    return ScopeDecision(True)


# Frasa yang tidak boleh muncul di keluaran AI mana pun (G6): janji kredit dan kepastian hasil.
FORBIDDEN_OUTPUT = re.compile(
    r"(pasti|dijamin|menjamin|dipastikan)\s+(akan\s+)?(disetujui|cair|lolos|untung|berhasil|diterima)"
    r"|jaminan\s+(kredit|pinjaman|untung|keuntungan)|100\s*%\s*(aman|pasti|untung)",
    re.IGNORECASE,
)


def forbidden_phrases(texts: list[str]) -> list[str]:
    found = []
    for t in texts:
        m = FORBIDDEN_OUTPUT.search(normalize(t).replace("%", " %"))
        if m:
            found.append(m.group(0))
    return found
