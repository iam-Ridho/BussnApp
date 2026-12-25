import json

import jsonschema
import pytest

from app.ai_gateway.gateway import CONTRACT_DIR, TASK_SCHEMAS, load_schema, validate_payload

FIXTURES = CONTRACT_DIR / "fixtures"


def test_semua_skema_valid_menurut_draft_2020_12():
    for files in TASK_SCHEMAS.values():
        for name in files:
            jsonschema.Draft202012Validator.check_schema(load_schema(name))


@pytest.mark.parametrize(
    ("fixture", "schema"),
    [
        ("task2_narrative.input.json", "task2_narrative.input.schema.json"),
        ("task2_narrative.output.json", "task2_narrative.output.schema.json"),
        ("task4_consult.input.json", "task4_consult.input.schema.json"),
        ("task4_consult.output.json", "task4_consult.output.schema.json"),
    ],
)
def test_fixture_contoh_prd_lolos_skema(fixture, schema):
    validate_payload(schema, json.loads((FIXTURES / fixture).read_text(encoding="utf-8")))


def test_skema_menolak_kolom_tidak_dikenal_dan_fakta_tanpa_display():
    out = json.loads((FIXTURES / "task2_narrative.output.json").read_text(encoding="utf-8"))
    validate_payload("task2_narrative.output.schema.json", out)
    with pytest.raises(jsonschema.ValidationError):
        validate_payload("task2_narrative.output.schema.json", {**out, "extra": 1})
    inp = json.loads((FIXTURES / "task2_narrative.input.json").read_text(encoding="utf-8"))
    inp["facts"]["omzet"] = {"value": 1}
    with pytest.raises(jsonschema.ValidationError):
        validate_payload("task2_narrative.input.schema.json", inp)


def test_skema_receipt_menerima_kolom_kosong_confidence_nol():
    empty = {"value": None, "confidence": 0}
    validate_payload(
        "task1_receipt.output.schema.json",
        {
            "request_id": "x", "merchant": empty, "date": empty, "items": [], "total": empty,
            "image_quality": {"readable": False, "blur_score": 0.9},
            "model": {"provider": "mock", "latency_ms": 0},
        },
    )
