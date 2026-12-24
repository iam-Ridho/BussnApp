"""Template tetap (guardrail G7): dipakai bila AI gagal, tidak disetujui, atau tak tersedia.

Seluruh kalimat dirakit dari `display` yang sudah dihitung kode, jadi selalu lolos validator
numerik dan skema."""

from typing import Any

from app.core.copy import DISCLAIMER_RENTANG

FALLBACK_LABEL = "penjelasan otomatis sederhana"


def _d(facts: dict[str, Any], key: str) -> str | None:
    f = facts.get(key)
    return f["display"] if f else None


def narrative_template(payload: dict[str, Any]) -> dict[str, Any]:
    facts = payload["facts"]
    label = payload["period"]["label"]
    parts: list[str] = []
    highlights: list[dict[str, Any]] = []

    omzet = _d(facts, "omzet")
    no_sales = omzet is None or (facts["omzet"]["value"] == 0 and "omzet_prev" not in facts)
    if no_sales:
        parts.append(f"Belum ada penjualan tercatat pada {label}.")
    else:
        sentence = f"Omzet {label} {omzet}"
        refs = ["omzet"]
        if "omzet_delta" in facts and "omzet_prev" in facts:
            sentence += (
                f", {facts['omzet_arah']['display']} {facts['omzet_delta']['display']} "
                f"dari periode sebelumnya ({facts['omzet_prev']['display']})"
            )
            refs += ["omzet_prev", "omzet_delta"]
        parts.append(sentence + ".")
        highlights.append({"text": f"Omzet {omzet}", "fact_refs": refs})

    if "nm" in facts:
        sentence = f"Margin bersih {facts['nm']['display']}"
        refs = ["nm"]
        if "nm_delta" in facts and "nm_prev" in facts:
            sentence += (
                f", {facts['nm_arah']['display']} {facts['nm_delta']['display']} "
                f"dari {facts['nm_prev']['display']}"
            )
            refs += ["nm_prev", "nm_delta"]
        parts.append(sentence + ".")
        highlights.append({"text": f"Margin bersih {facts['nm']['display']}", "fact_refs": refs})

    if "runway" in facts:
        parts.append(f"Kas cukup untuk {facts['runway']['display']} pengeluaran.")

    problems = payload.get("problems", [])
    if problems:
        titles = ", ".join(p["title"] for p in problems[:3])
        parts.append(f"Perlu diperhatikan: {titles}.")
        first = problems[0]
        highlights.append({"text": first["title"], "fact_refs": first["fact_refs"][:3]})

    highlights = [h for h in highlights if h["fact_refs"]][:5]
    return {
        "narrative": " ".join(parts),
        "highlights": highlights,
        "caveat": f"Keyakinan {payload['confidence']['display']}.",
    }


# --------------------------------------------------------------------------- Tugas 3: kartu aksi

# rule_id -> (judul <= 60 karakter, langkah maks 3). Tanpa angka sendiri; "{w}" = target minggu
# dari kode (sudah ada di masukan, jadi lolos validator numerik).
ACTION_TEMPLATES: dict[str, tuple[str, list[str]]] = {
    "R01": (
        "Pulihkan margin yang turun",
        [
            "Bandingkan harga beli bahan dan harga jual produk utama dengan periode sebelumnya.",
            "Naikkan harga sedikit atau kecilkan porsi pada produk yang marginnya paling turun.",
            "Cek lagi laporan margin setelah {w} minggu.",
        ],
    ),
    "R02": (
        "Kurangi ketergantungan pada biaya bahan baku",
        [
            "Minta penawaran harga dari minimal dua pemasok untuk bahan terbesar.",
            "Beli bahan yang sering dipakai dalam jumlah lebih besar bila harganya lebih murah.",
            "Pantau lagi porsi biaya bahan setelah {w} minggu.",
        ],
    ),
    "R03": (
        "Pisahkan uang pribadi dari uang usaha",
        [
            "Tandai semua pengeluaran pribadi yang tercatat di akun usaha.",
            "Tetapkan jumlah gaji pemilik tiap bulan dan ambil hanya sejumlah itu.",
            "Cek lagi porsi uang pribadi setelah {w} minggu.",
        ],
    ),
    "R04": (
        "Pisahkan rekening usaha dari rekening pribadi",
        [
            "Buka rekening atau dompet digital khusus untuk usaha.",
            "Pindahkan semua penerimaan dan pembayaran usaha ke rekening itu.",
        ],
    ),
    "R05": (
        "Amankan kas agar tidak cepat habis",
        [
            "Tunda pembelian yang belum mendesak dan tagih piutang yang sudah jatuh tempo.",
            "Susun daftar pengeluaran wajib minggu ini dan bayar yang paling mendesak dahulu.",
            "Hitung ulang kas setelah {w} minggu.",
        ],
    ),
    "R06": (
        "Naikkan omzet harian ke titik impas",
        [
            "Fokuskan promosi pada produk dengan margin tertinggi.",
            "Tinjau biaya tetap yang masih bisa dikurangi atau dinegosiasikan.",
            "Bandingkan omzet harian dengan titik impas setelah {w} minggu.",
        ],
    ),
    "R07": (
        "Perkuat kemampuan membayar cicilan",
        [
            "Sisihkan dana cicilan di awal bulan sebelum dipakai untuk keperluan lain.",
            "Hubungi pemberi pinjaman bila perlu membicarakan jadwal pembayaran.",
        ],
    ),
    "R08": (
        "Catat transaksi setiap hari",
        [
            "Pasang pengingat harian di ponsel untuk mencatat penjualan.",
            "Catat penjualan segera setelah transaksi, jangan menunggu malam.",
            "Lihat kembali kebiasaan pencatatan setelah {w} minggu.",
        ],
    ),
    "R09": (
        "Urus NIB usaha",
        [
            "Siapkan KTP dan data usaha, lalu daftar NIB lewat layanan resmi OSS.",
            "Simpan salinan NIB untuk keperluan administrasi dan pengajuan pembiayaan.",
        ],
    ),
    "R10": (
        "Pulihkan omzet yang turun",
        [
            "Hubungi kembali pelanggan tetap dan tawarkan produk andalan.",
            "Coba satu promosi sederhana yang bisa langsung dijalankan.",
            "Bandingkan omzet setelah {w} minggu.",
        ],
    ),
    "R11": (
        "Perbaiki produk bermargin rendah",
        [
            "Naikkan harga jual atau turunkan biaya bahan pada produk bermargin rendah.",
            "Dorong penjualan produk yang marginnya lebih tinggi.",
            "Cek lagi margin produk setelah {w} minggu.",
        ],
    ),
}
_DEFAULT_ACTION = (
    "Tindak lanjuti masalah ini",
    ["Tinjau angka pemicunya di laporan.", "Tentukan satu langkah kecil yang bisa dikerjakan."],
)


def action_plan_template(payload: dict[str, Any]) -> dict[str, Any]:
    cards = []
    for p in payload["problems"]:
        title, steps = ACTION_TEMPLATES.get(p["rule_id"], _DEFAULT_ACTION)
        refs = [k for k in ("pemicu", "dampak") if k in p["facts"]]
        cards.append(
            {
                "problem_id": p["problem_id"],
                "title": title[: payload["constraints"]["max_title_chars"]],
                "steps": [s.format(w=p["target_weeks"]) for s in steps][
                    : payload["constraints"]["max_steps_per_card"]
                ],
                "why": f"Pemicunya: {p['facts']['pemicu']['display']}.",
                "fact_refs": refs,
            }
        )
    return {"cards": cards}


# --------------------------------------------------------------------------- Tugas 4: konsultasi

UNAVAILABLE_ANSWER = (
    "Maaf, aku belum bisa menjawab dengan aman saat ini. Coba lagi sebentar lagi, atau lihat "
    "angka lengkapnya di tab Laporan."
)


def consult_template(payload: dict[str, Any]) -> dict[str, Any]:
    """Jawaban aman berbasis fakta. Dipakai penyedia mock dan sebagai jalan terakhir."""
    from app.ai_gateway.scope import check_scope

    decision = check_scope(payload["question"])
    if not decision.in_scope:
        return {
            "scope": "out_of_scope",
            "answer": decision.message or "",
            "fact_refs": [],
            "refusal_reason": decision.code,
        }
    snap = payload["snapshot"]
    facts = snap["facts"]
    label = snap["period"]["label"]
    refs = [k for k in ("omzet", "nm") if k in facts]
    if not refs:
        return {
            "scope": "out_of_scope",
            "answer": "Belum ada cukup data untuk menjawab itu. Catat beberapa transaksi dulu.",
            "fact_refs": [],
            "refusal_reason": "data_belum_cukup",
        }
    parts = []
    if "omzet" in facts:
        parts.append(f"omzet {facts['omzet']['display']}")
    if "nm" in facts:
        parts.append(f"margin bersih {facts['nm']['display']}")
    answer = f"Pada {label}, " + " dan ".join(parts) + "."
    for p in snap["problems"][:2]:
        answer += f" Yang perlu diperhatikan: {p['title']}."
        refs += [r for r in p["fact_refs"][:1] if r not in refs]
    return {"scope": "in_scope", "answer": answer, "fact_refs": refs, "refusal_reason": None}


def consult_unavailable() -> dict[str, Any]:
    return {
        "scope": "out_of_scope",
        "answer": UNAVAILABLE_ANSWER,
        "fact_refs": [],
        "refusal_reason": "layanan_ai_tidak_tersedia",
    }


# --------------------------------------------------------------------------- Tugas 5: growth plan

GOAL_LABELS = {
    "tambah_alat": "menambah alat usaha",
    "buka_cabang": "membuka cabang",
    "tambah_stok": "menambah stok",
}
GROWTH_STAGE_TEXT: dict[int, tuple[str, list[str], str]] = {
    1: (
        "Siapkan dana dan pastikan kas tetap aman sebelum {goal}.",
        [
            "Sisihkan modal kerja sebesar {mk_min} sampai {mk_maks}.",
            "Kumpulkan penawaran dari minimal dua pemasok atau penyedia.",
        ],
        "Dana modal kerja sudah terpisah dari kas harian.",
    ),
    2: (
        "Jalankan rencana {goal} secara bertahap.",
        [
            "Mulai dari porsi kecil dulu, jangan langsung memakai seluruh dana.",
            "Catat semua pengeluaran terkait rencana ini dengan kategori yang jelas.",
        ],
        "Pengeluaran rencana tercatat dan tidak melebihi anggaran.",
    ),
    3: (
        "Evaluasi hasilnya dan putuskan langkah berikutnya.",
        [
            "Bandingkan omzet dan margin dengan sebelum rencana dijalankan.",
            "Putuskan lanjut, tahan, atau sesuaikan rencana berdasarkan angka.",
        ],
        "Omzet dan margin tidak lebih buruk dari sebelum rencana dijalankan.",
    ),
}


def growth_plan_template(payload: dict[str, Any]) -> dict[str, Any]:
    c = payload["computed"]
    goal = GOAL_LABELS.get(payload["goal"], "rencana tumbuh")
    ringkasan = (
        f"Untuk {goal}, kebutuhan dana kira-kira {c['kebutuhan_min']['display']} sampai "
        f"{c['kebutuhan_maks']['display']}."
    )
    if "payback_min" in c and "payback_maks" in c:
        ringkasan += (
            f" Perkiraan balik modal {c['payback_min']['display']} sampai "
            f"{c['payback_maks']['display']}."
        )
    if not payload["gate"]["met"]:
        ringkasan = "Belum disarankan dijalankan sekarang; perbaiki dulu masalah prioritas. " + (
            ringkasan
        )
    stages = []
    for st in payload["stage_template"]:
        tujuan, aktivitas, indikator = GROWTH_STAGE_TEXT.get(st["tahap"], GROWTH_STAGE_TEXT[3])
        fmt = {
            "goal": goal,
            "mk_min": c["modal_kerja_min"]["display"],
            "mk_maks": c["modal_kerja_maks"]["display"],
        }
        refs = ["modal_kerja_min", "modal_kerja_maks"] if st["tahap"] == 1 else ["kebutuhan_min"]
        stages.append(
            {
                "tahap": st["tahap"],
                "minggu": st["minggu"],
                "tujuan": tujuan.format(**fmt),
                "aktivitas": [a.format(**fmt) for a in aktivitas],
                "indikator_keberhasilan": indikator,
                "fact_refs": refs,
            }
        )
    return {
        "ringkasan": ringkasan,
        "stages": stages,
        "caveat": DISCLAIMER_RENTANG,
    }
