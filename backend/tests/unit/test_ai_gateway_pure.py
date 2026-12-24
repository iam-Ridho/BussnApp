import json
from decimal import Decimal

import pytest

from app.ai_gateway import facts_builder as fb
from app.ai_gateway.gateway import (
    CONTRACT_DIR,
    TASK_SPECS,
    semantic_problems,
    validate_payload,
)
from app.ai_gateway.numbers import (
    collect_allowed_numbers,
    extract_numbers,
    missing_refs,
    numeric_violations,
)
from app.ai_gateway.templates import narrative_template
from tests.golden.scenario import build_all

BUILDER_DIR = CONTRACT_DIR / "fixtures" / "builder"
SCHEMAS = {
    "task2_narrative.input.json": "task2_narrative.input.schema.json",
    "task3_action_plan.input.json": "task3_action_plan.input.schema.json",
    "task4_consult.input.json": "task4_consult.input.schema.json",
    "task5_growth_plan.input.json": "task5_growth_plan.input.schema.json",
}
D = Decimal


@pytest.mark.parametrize(
    ("text", "expected"),
    [
        ("Rp18.450.000", [D(18450000)]),
        ("margin 11,2% naik 8,4 poin", [D("11.2"), D("8.4")]),
        ("sekitar 2 juta atau 500 ribu", [D(2_000_000), D(500_000)]),
        ("1,5 juta rupiah", [D(1_500_000)]),
        ("tanggal 2026-10-31", [D(2026), D(10), D(31)]),
        ("kode R01 dan Q4", []),  # angka yang menempel pada huruf bukan angka data
        ("tanpa angka sama sekali", []),
        ("1.234,5", [D("1234.5")]),
    ],
)
def test_ekstraksi_angka_format_indonesia(text, expected):
    assert extract_numbers(text) == expected


def test_angka_di_luar_fakta_terdeteksi_dan_format_setara_diterima():
    payload = {"facts": {"omzet": {"value": 18450000, "display": "Rp18.450.000"}}}
    allowed = collect_allowed_numbers(payload)
    assert numeric_violations(["Omzet Rp18.450.000"], allowed) == []
    assert numeric_violations(["Omzet sekitar 18,45 juta"], allowed) == []  # setara
    assert numeric_violations(["Omzet 19 juta"], allowed) == ["19000000"]
    assert numeric_violations(["Naik 12%"], allowed) == ["12"]


def test_himpunan_izin_mengabaikan_id_teknis_dan_menerima_rasio_sebagai_persen():
    payload = {"request_id": "99999999-aaaa", "facts": {"nm": {"value": 0.112, "display": "11,2%"}}}
    allowed = collect_allowed_numbers(payload)
    assert D(99999999) not in allowed
    assert numeric_violations(["Margin 11,2%"], allowed) == []


def test_missing_refs():
    assert missing_refs(["a", "b"], {"a"}) == ["b"]


def test_builder_sesuai_skema_dan_fixture_terkunci():
    for name, payload in build_all().items():
        validate_payload(SCHEMAS[name], payload)
        expected = json.loads((BUILDER_DIR / name).read_text(encoding="utf-8"))
        assert json.loads(json.dumps(payload)) == expected, f"{name}: ekspor ulang fixture"


def test_builder_tanpa_pii_dan_ukuran_di_bawah_batas():
    for payload in build_all().values():
        text = json.dumps(payload, ensure_ascii=False)
        assert "@" not in text
        assert len(text.encode()) < fb.MAX_INPUT_BYTES


def test_assert_no_pii_menolak_email_nomor_panjang_dan_identitas():
    with pytest.raises(fb.PrivacyViolation):
        fb.assert_no_pii({"x": "hubungi andi@contoh.id"})
    with pytest.raises(fb.PrivacyViolation):
        fb.assert_no_pii({"x": "rek 1234567890123"})
    with pytest.raises(fb.PrivacyViolation):
        fb.assert_no_pii({"x": "milik Warung Bu Sari"}, forbidden=("warung bu sari",))
    fb.assert_no_pii({"request_id": "00000000-0000-4000-8000-000000000001"})


def test_label_periode():
    from datetime import date

    assert fb.period_label(date(2026, 10, 1), date(2026, 10, 31)) == "Oktober 2026"
    assert fb.period_label(date(2026, 12, 1), date(2026, 12, 31)) == "Desember 2026"
    assert fb.period_label(date(2026, 10, 5), date(2026, 10, 20)) == (
        "5 Oktober 2026 sampai 20 Oktober 2026"
    )


def test_template_narasi_selalu_lolos_skema_validator_angka_dan_batas_kata():
    payload = build_all()["task2_narrative.input.json"]
    out = narrative_template(payload)
    validate_payload("task2_narrative.output.schema.json", out)
    numeric, others = semantic_problems(TASK_SPECS["narrative"], payload, out)
    assert numeric == [] and others == []
    assert len(out["narrative"].split()) <= 120


def test_template_tanpa_penjualan():
    payload = build_all()["task2_narrative.input.json"]
    payload = json.loads(json.dumps(payload))
    payload["facts"] = {"omzet": {"value": 0, "display": "Rp0"}}
    payload["problems"] = []
    out = narrative_template(payload)
    assert "Belum ada penjualan" in out["narrative"]
    validate_payload("task2_narrative.output.schema.json", out)


def test_validator_semantik_menolak_angka_karangan_ref_hilang_dan_narasi_panjang():
    payload = build_all()["task2_narrative.input.json"]
    good = narrative_template(payload)
    spec = TASK_SPECS["narrative"]

    bad_num = {**good, "narrative": good["narrative"] + " Laba Rp99.999.999."}
    numeric, _ = semantic_problems(spec, payload, bad_num)
    assert "99999999" in numeric

    bad_ref = {**good, "highlights": [{"text": "x", "fact_refs": ["tidak_ada"]}]}
    _, others = semantic_problems(spec, payload, bad_ref)
    assert any("tidak_ada" in o for o in others)

    long = {**good, "narrative": " ".join(["kata"] * 121)}
    _, others = semantic_problems(spec, payload, long)
    assert any("121 kata" in o for o in others)

    empty_refs = {**good, "highlights": [{"text": "x", "fact_refs": []}]}
    _, others = semantic_problems(spec, payload, empty_refs)
    assert any("tanpa fact_refs" in o for o in others)


def test_angka_dari_pertanyaan_pengguna_boleh_diulang():
    allowed = collect_allowed_numbers({"facts": {}}, extra_text="berapa untung 3 bulan?")
    assert numeric_violations(["Selama 3 bulan terakhir"], allowed) == []
