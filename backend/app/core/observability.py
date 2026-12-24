"""Sentry (K8) dengan penyaringan data pribadi sebelum event dikirim."""

import logging
from typing import Any

from app.core.config import get_settings

log = logging.getLogger(__name__)

_SENSITIVE_HEADERS = {"authorization", "cookie", "x-api-key", "set-cookie"}
_SENSITIVE_KEYS = {
    "password",
    "kata_sandi",
    "token",
    "access_token",
    "refresh_token",
    "email",
    "question",
    "content",
    "ocr_json",
    "description",
}


def _scrub(value: Any) -> Any:
    if isinstance(value, dict):
        return {
            k: "[disaring]" if str(k).lower() in _SENSITIVE_KEYS else _scrub(v)
            for k, v in value.items()
        }
    if isinstance(value, list):
        return [_scrub(v) for v in value]
    return value


def scrub_event(event: dict[str, Any], hint: Any = None) -> dict[str, Any]:
    """Buang isi permintaan, header rahasia, cookie, dan identitas pengguna dari event Sentry."""
    req = event.get("request")
    if isinstance(req, dict):
        req.pop("data", None)
        req.pop("cookies", None)
        req.pop("query_string", None)
        headers = req.get("headers")
        if isinstance(headers, dict):
            req["headers"] = {
                k: ("[disaring]" if k.lower() in _SENSITIVE_HEADERS else v)
                for k, v in headers.items()
            }
    user = event.get("user")
    if isinstance(user, dict):
        event["user"] = {"id": user["id"]} if "id" in user else {}
    for key in ("extra", "contexts"):
        if key in event:
            event[key] = _scrub(event[key])
    return event


def init_sentry() -> bool:
    dsn = get_settings().sentry_dsn
    if not dsn:
        return False
    import sentry_sdk

    sentry_sdk.init(
        dsn=dsn,
        environment=get_settings().app_env,
        send_default_pii=False,
        traces_sample_rate=0.0,
        before_send=scrub_event,  # type: ignore[arg-type]
    )
    log.info("Sentry aktif")
    return True
