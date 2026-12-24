"""Penghapusan data pribadi dari teks bebas pengguna sebelum dikirim ke penyedia AI (PDP-04, G9).

Teks asli tetap disimpan terenkripsi di riwayat chat milik pengguna; hanya salinan yang
dikirim ke AI yang disamarkan. Angka uang yang ditulis dengan pemisah (Rp12.500.000) tidak
tersentuh; deretan 10 digit atau lebih tanpa pemisah dianggap nomor identitas atau rekening."""

import re

_EMAIL = re.compile(r"[\w.+-]+@[\w-]+(?:\.[\w-]+)+")
_PHONE = re.compile(r"(?<![\w.])(?:\+62|62|0)[\s-]?8\d{1,2}[\s-]?\d{3,4}[\s-]?\d{2,5}(?![\w])")
_LONG_DIGITS = re.compile(r"(?<![\w.])\d{10,}(?![\w])")
_SPACED_DIGITS = re.compile(r"(?<![\w.])\d{4}(?:[\s-]\d{4}){2,}(?![\w])")


def redact_pii(text: str) -> str:
    out = _EMAIL.sub("[email]", text)
    out = _PHONE.sub("[nomor]", out)
    out = _SPACED_DIGITS.sub("[nomor]", out)
    return _LONG_DIGITS.sub("[nomor]", out)
