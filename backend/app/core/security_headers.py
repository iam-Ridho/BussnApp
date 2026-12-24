"""Header keamanan pada setiap respons (PDP-05, PRD 5.2).

HSTS memaksa klien memakai HTTPS; TLS 1.3 sendiri dikonfigurasi di terminator TLS (lihat
deploy/nginx-tls.conf.example) dan diverifikasi dengan pemindaian di staging. `no-store` mencegah
data keuangan tersimpan di cache perantara atau peramban."""

from starlette.types import ASGIApp, Message, Receive, Scope, Send

HEADERS = {
    b"strict-transport-security": b"max-age=31536000; includeSubDomains",
    b"x-content-type-options": b"nosniff",
    b"x-frame-options": b"DENY",
    b"referrer-policy": b"no-referrer",
    b"cache-control": b"no-store",
}


class SecurityHeadersMiddleware:
    def __init__(self, app: ASGIApp) -> None:
        self.app = app

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if scope["type"] != "http":
            await self.app(scope, receive, send)
            return

        async def send_with_headers(message: Message) -> None:
            if message["type"] == "http.response.start":
                existing = {k.lower() for k, _ in message.get("headers", [])}
                message["headers"] = [
                    *message.get("headers", []),
                    *((k, v) for k, v in HEADERS.items() if k not in existing),
                ]
            await send(message)

        await self.app(scope, receive, send_with_headers)
