"""Jejak audit untuk akses dan perubahan data sensitif (PRD 5.1: audit_logs).

Best-effort: kegagalan menulis audit dicatat tetapi tidak menggagalkan tindakan pengguna.
Jangan pernah memasukkan email, kata sandi, token, atau isi pesan ke `meta`."""

import ipaddress
import json
import logging
from typing import Any
from uuid import UUID

from fastapi import Request
from sqlalchemy import text

from app.core.db import plain_session

log = logging.getLogger(__name__)

ACTIONS = frozenset(
    {
        "auth.register",
        "auth.login",
        "auth.login_failed",
        "auth.login_locked",
        "consent.update",
        "account.export_requested",
        "account.export_downloaded",
        "account.delete_requested",
        "account.deleted",
        "bank_pack.read",
    }
)
_FORBIDDEN_META_KEYS = {"email", "password", "kata_sandi", "token", "content", "question", "phone"}


def truncate_ip(ip: str | None) -> str | None:
    """IPv4 -> /24, IPv6 -> /48 (minimisasi data)."""
    if not ip:
        return None
    try:
        addr = ipaddress.ip_address(ip)
    except ValueError:
        return None
    prefix = 24 if addr.version == 4 else 48
    return (
        str(ipaddress.ip_network(f"{addr}/{prefix}", strict=False).network_address) + f"/{prefix}"
    )


def client_ip(request: Request | None) -> str | None:
    return request.client.host if request is not None and request.client else None


async def audit(
    action: str,
    *,
    user_id: UUID | None = None,
    business_id: UUID | None = None,
    entity: str | None = None,
    entity_id: str | None = None,
    request: Request | None = None,
    meta: dict[str, Any] | None = None,
) -> None:
    if action not in ACTIONS:
        raise ValueError(f"aksi audit tidak dikenal: {action}")
    meta = meta or {}
    if _FORBIDDEN_META_KEYS & {k.lower() for k in meta}:
        raise ValueError("meta audit tidak boleh memuat data pribadi")
    try:
        async with plain_session() as s:
            await s.execute(
                text(
                    "INSERT INTO audit_logs (user_id, business_id, action, entity, entity_id, "
                    "ip, meta) VALUES (:u, :b, :a, :e, :ei, :ip, CAST(:m AS jsonb))"
                ),
                {
                    "u": user_id,
                    "b": business_id,
                    "a": action,
                    "e": entity,
                    "ei": entity_id,
                    "ip": truncate_ip(client_ip(request)),
                    "m": json.dumps(meta),
                },
            )
    except Exception:
        log.exception("gagal menulis audit_logs untuk %s", action)
