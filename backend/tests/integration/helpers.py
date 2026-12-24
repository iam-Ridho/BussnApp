"""Fungsi bantu untuk tes integrasi (bukan fixture)."""

import uuid
from dataclasses import dataclass, field

PASSWORD = "kataSandiKuat123"
CONSENTS = [
    {"type": "financial_processing", "version": "v1", "granted": True},
    {"type": "ai_processing", "version": "v1", "granted": True},
]
PROFILE = {
    "jenis_usaha": "kuliner",
    "lama_usaha_bulan": 12,
    "jumlah_karyawan": 2,
    "nib_status": "belum",
    "rekening_terpisah": False,
}


def new_email() -> str:
    return f"it-{uuid.uuid4().hex[:10]}@example.com"


@dataclass
class Session:
    email: str
    access_token: str
    refresh_token: str
    business_id: str | None = None
    headers: dict = field(default_factory=dict)


async def signup(client, with_business=True) -> Session:
    email = new_email()
    r = await client.post(
        "/api/v1/auth/register",
        json={"email": email, "password": PASSWORD, "consents": CONSENTS},
    )
    assert r.status_code == 201, r.text
    r = await client.post("/api/v1/auth/login", json={"email": email, "password": PASSWORD})
    assert r.status_code == 200, r.text
    tokens = r.json()
    s = Session(
        email=email,
        access_token=tokens["access_token"],
        refresh_token=tokens["refresh_token"],
        headers={"Authorization": f"Bearer {tokens['access_token']}"},
    )
    if with_business:
        r = await client.put("/api/v1/business/profile", json=PROFILE, headers=s.headers)
        assert r.status_code == 200, r.text
        s.business_id = r.json()["id"]
    return s


def tx_payload(**kw):
    base = {
        "client_uuid": str(uuid.uuid4()),
        "type": "sale",
        "amount": 1000,
        "occurred_on": "2026-11-10",
    }
    base.update(kw)
    return base
