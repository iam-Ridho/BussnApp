"""Endpoint profil & setup awal usaha (PRD A-04, A-05, 5.3)."""

from typing import Annotated, Literal
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError

from app.core.db import tenant_session
from app.core.deps import (
    get_current_business_id,
    get_current_user_id,
    resolve_user_business_id,
)
from app.rule_engine.diagnosis_awal import DiagnosisAwalInput, diagnosis_awal

router = APIRouter(prefix="/business", tags=["business"])


class BusinessProfileIn(BaseModel):
    name: str | None = Field(default=None, max_length=120)
    jenis_usaha: str = Field(min_length=1, max_length=80)
    lama_usaha_bulan: int = Field(ge=0)
    jumlah_karyawan: int = Field(ge=0)
    nib_status: Literal["punya", "proses", "belum"]
    rekening_terpisah: bool


class BusinessOut(BaseModel):
    id: UUID
    name: str | None
    jenis_usaha: str
    lama_usaha_bulan: int
    jumlah_karyawan: int
    nib_status: str
    rekening_terpisah: bool
    modal_awal: int
    setup_complete: bool
    timezone: str
    data_version: int


class AccountOut(BaseModel):
    id: UUID
    name: str
    kind: str
    is_business: bool
    opening_balance: int


class SetupAssetIn(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    value: int = Field(ge=0)


class SetupAssetOut(BaseModel):
    id: UUID
    name: str
    value: int


class SetupDebtIn(BaseModel):
    creditor: str = Field(min_length=1, max_length=120)
    remaining: int = Field(ge=0)
    monthly_installment: int = Field(default=0, ge=0)


class SetupDebtOut(BaseModel):
    id: UUID
    creditor: str
    remaining: int
    monthly_installment: int
    active: bool


class StockInitialIn(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    qty: float = Field(ge=0)
    unit: str = Field(default="pcs", max_length=32)


class BusinessSetupIn(BaseModel):
    saldo_kas_awal: int = Field(default=0, ge=0)
    modal_awal: int = Field(default=0, ge=0)
    assets: list[SetupAssetIn] = Field(default_factory=list)
    debts: list[SetupDebtIn] = Field(default_factory=list)
    stok_awal: list[StockInitialIn] = Field(default_factory=list)
    lewati: bool = False


class DiagnosisAwalOut(BaseModel):
    skor: int
    n_ind: int
    provisional: bool


class BusinessSetupOut(BaseModel):
    setup_complete: bool
    data_version: int
    diagnosis_awal: DiagnosisAwalOut


class BusinessDetailOut(BaseModel):
    business: BusinessOut
    accounts: list[AccountOut]
    assets: list[SetupAssetOut]
    debts: list[SetupDebtOut]


@router.get("", response_model=BusinessDetailOut)
async def get_business(
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> BusinessDetailOut:
    async with tenant_session(bid) as s:
        b = (
            await s.execute(
                text(
                    "SELECT id, name, jenis_usaha, lama_usaha_bulan, jumlah_karyawan, "
                    "nib_status, rekening_terpisah, modal_awal, setup_complete, timezone, "
                    "data_version FROM businesses WHERE id = :bid"
                ),
                {"bid": bid},
            )
        ).one()
        accs = (
            await s.execute(
                text(
                    "SELECT id, name, kind, is_business, opening_balance "
                    "FROM accounts ORDER BY created_at"
                )
            )
        ).all()
        assets = (
            await s.execute(text("SELECT id, name, value FROM setup_assets ORDER BY created_at"))
        ).all()
        debts = (
            await s.execute(
                text(
                    "SELECT id, creditor, remaining, monthly_installment, active "
                    "FROM setup_debts ORDER BY created_at"
                )
            )
        ).all()

    return BusinessDetailOut(
        business=BusinessOut(
            id=b.id,
            name=b.name,
            jenis_usaha=b.jenis_usaha,
            lama_usaha_bulan=b.lama_usaha_bulan,
            jumlah_karyawan=b.jumlah_karyawan,
            nib_status=b.nib_status,
            rekening_terpisah=b.rekening_terpisah,
            modal_awal=b.modal_awal,
            setup_complete=b.setup_complete,
            timezone=b.timezone,
            data_version=b.data_version,
        ),
        accounts=[
            AccountOut(
                id=a.id,
                name=a.name,
                kind=a.kind,
                is_business=a.is_business,
                opening_balance=a.opening_balance,
            )
            for a in accs
        ],
        assets=[SetupAssetOut(id=a.id, name=a.name, value=a.value) for a in assets],
        debts=[
            SetupDebtOut(
                id=d.id,
                creditor=d.creditor,
                remaining=d.remaining,
                monthly_installment=d.monthly_installment,
                active=d.active,
            )
            for d in debts
        ],
    )


@router.put("/profile", response_model=BusinessOut)
async def upsert_profile(
    body: BusinessProfileIn,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
) -> BusinessOut:
    existing_bid = await resolve_user_business_id(user_id)
    row = None
    if existing_bid is None:
        bid = uuid4()
        try:
            async with tenant_session(bid) as s:
                row = (
                    await s.execute(
                        text(
                            "INSERT INTO businesses "
                            "(id, user_id, name, jenis_usaha, lama_usaha_bulan, jumlah_karyawan, "
                            "nib_status, rekening_terpisah, data_version) "
                            "VALUES (:bid, :uid, :name, :jenis, :lama, :karyawan, :nib, :rek, 1) "
                            "RETURNING id, name, jenis_usaha, lama_usaha_bulan, jumlah_karyawan, "
                            "nib_status, rekening_terpisah, modal_awal, setup_complete, timezone, "
                            "data_version"
                        ),
                        {
                            "bid": bid,
                            "uid": user_id,
                            "name": body.name,
                            "jenis": body.jenis_usaha,
                            "lama": body.lama_usaha_bulan,
                            "karyawan": body.jumlah_karyawan,
                            "nib": body.nib_status,
                            "rek": body.rekening_terpisah,
                        },
                    )
                ).one()
                await s.execute(
                    text(
                        "INSERT INTO accounts "
                        "(business_id, name, kind, is_business, opening_balance) "
                        "VALUES (:bid, 'Kas Utama', 'kas', true, 0)"
                    ),
                    {"bid": bid},
                )
        except IntegrityError as exc:
            # Dua permintaan pertama bersamaan: yang kalah cukup memperbarui usaha yang menang.
            if getattr(exc.orig, "sqlstate", None) != "23505":
                raise
            existing_bid = await resolve_user_business_id(user_id)
            if existing_bid is None:
                raise
    if row is None:
        async with tenant_session(existing_bid) as s:
            row = (
                await s.execute(
                    text(
                        "UPDATE businesses SET "
                        "name = :name, jenis_usaha = :jenis, lama_usaha_bulan = :lama, "
                        "jumlah_karyawan = :karyawan, nib_status = :nib, "
                        "rekening_terpisah = :rek, data_version = data_version + 1 "
                        "WHERE id = :bid "
                        "RETURNING id, name, jenis_usaha, lama_usaha_bulan, jumlah_karyawan, "
                        "nib_status, rekening_terpisah, modal_awal, setup_complete, timezone, "
                        "data_version"
                    ),
                    {
                        "bid": existing_bid,
                        "name": body.name,
                        "jenis": body.jenis_usaha,
                        "lama": body.lama_usaha_bulan,
                        "karyawan": body.jumlah_karyawan,
                        "nib": body.nib_status,
                        "rek": body.rekening_terpisah,
                    },
                )
            ).one()

    return BusinessOut(
        id=row.id,
        name=row.name,
        jenis_usaha=row.jenis_usaha,
        lama_usaha_bulan=row.lama_usaha_bulan,
        jumlah_karyawan=row.jumlah_karyawan,
        nib_status=row.nib_status,
        rekening_terpisah=row.rekening_terpisah,
        modal_awal=row.modal_awal,
        setup_complete=row.setup_complete,
        timezone=row.timezone,
        data_version=row.data_version,
    )


@router.put("/setup", response_model=BusinessSetupOut)
async def update_setup(
    body: BusinessSetupIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> BusinessSetupOut:
    setup_complete = not body.lewati
    async with tenant_session(bid) as s:
        biz = (
            await s.execute(
                text(
                    "UPDATE businesses SET modal_awal = :modal, setup_complete = :sc, "
                    "data_version = data_version + 1 WHERE id = :bid "
                    "RETURNING nib_status, rekening_terpisah, setup_complete, data_version"
                ),
                {"modal": body.modal_awal, "sc": setup_complete, "bid": bid},
            )
        ).one()

        kas_row = (
            await s.execute(
                text("SELECT id FROM accounts WHERE kind = 'kas' AND is_business = true LIMIT 1")
            )
        ).first()
        if kas_row is not None:
            await s.execute(
                text("UPDATE accounts SET opening_balance = :bal WHERE id = :aid"),
                {"bal": body.saldo_kas_awal, "aid": kas_row.id},
            )
        else:
            await s.execute(
                text(
                    "INSERT INTO accounts (business_id, name, kind, is_business, opening_balance) "
                    "VALUES (:bid, 'Kas Utama', 'kas', true, :bal)"
                ),
                {"bid": bid, "bal": body.saldo_kas_awal},
            )

        await s.execute(text("DELETE FROM setup_assets"))
        for asset in body.assets:
            await s.execute(
                text("INSERT INTO setup_assets (business_id, name, value) VALUES (:bid, :n, :v)"),
                {"bid": bid, "n": asset.name, "v": asset.value},
            )

        await s.execute(text("DELETE FROM setup_debts"))
        for debt in body.debts:
            await s.execute(
                text(
                    "INSERT INTO setup_debts "
                    "(business_id, creditor, remaining, monthly_installment, active) "
                    "VALUES (:bid, :c, :r, :m, true)"
                ),
                {
                    "bid": bid,
                    "c": debt.creditor,
                    "r": debt.remaining,
                    "m": debt.monthly_installment,
                },
            )

    total_aset = body.saldo_kas_awal + sum(a.value for a in body.assets)
    total_utang = sum(d.remaining for d in body.debts)
    diag = diagnosis_awal(
        DiagnosisAwalInput(
            nib_punya=(biz.nib_status == "punya"),
            rekening_terpisah=biz.rekening_terpisah,
            setup_lengkap=biz.setup_complete,
            total_utang=total_utang,
            total_aset=total_aset,
        )
    )
    return BusinessSetupOut(
        setup_complete=biz.setup_complete,
        data_version=biz.data_version,
        diagnosis_awal=DiagnosisAwalOut(
            skor=diag.skor,
            n_ind=diag.n_ind,
            provisional=diag.provisional,
        ),
    )
