"""Bounded, single-process safeguards for the public demo API."""

import math
import time
from collections import deque
from threading import Lock

from starlette.datastructures import MutableHeaders
from starlette.requests import Request
from starlette.responses import JSONResponse
from starlette.types import ASGIApp, Message, Receive, Scope, Send

MAX_BODY = 32 * 1024
HEADERS = {
    "Cache-Control": "no-store",
    "X-Content-Type-Options": "nosniff",
    "X-Frame-Options": "DENY",
    "Referrer-Policy": "no-referrer",
    "Permissions-Policy": "camera=(), microphone=(), geolocation=()",
}
AUTH_PATHS = {
    "/api/v1/identity/register": "auth",
    "/api/v1/identity/login": "auth",
    "/api/v1/identity/demo": "demo",
}


class RateLimits:
    """Sliding 60-second windows. Never key by credentials or user input."""

    def __init__(self):
        self.budgets = {"auth": 12, "demo": 6, "gemini": 6, "provider": 30}
        self.windows = {}
        self.lock = Lock()
        self.next_sweep = 0.0

    def retry_after(self, category: str, peer: str) -> int:
        keys = [(category, peer)]
        if category == "gemini":
            keys.append(("provider", "*"))
        with self.lock:
            now = time.monotonic()
            if now >= self.next_sweep:
                self.windows = {k: q for k, q in self.windows.items() if q and q[-1] > now - 60}
                self.next_sweep = now + 60
            for key in keys:
                if key not in self.windows and len(self.windows) >= 4096:
                    return 60
                hits = self.windows.setdefault(key, deque())
                while hits and hits[0] <= now - 60:
                    hits.popleft()
                if len(hits) >= self.budgets[key[0]]:
                    return max(1, math.ceil(hits[0] + 60 - now))
            for key in keys:
                self.windows[key].append(now)
            return 0


def client_host(request: Request) -> str:
    return request.client.host if request.client else "unknown"


class ApiGuard:
    def __init__(self, app: ASGIApp):
        self.app = app

    async def __call__(self, scope: Scope, receive: Receive, send: Send):
        if scope["type"] != "http":
            return await self.app(scope, receive, send)
        path = scope["path"].removeprefix(scope.get("root_path", ""))
        if not path.startswith("/api/"):
            return await self.app(scope, receive, send)

        async def secured(message: Message):
            if message["type"] == "http.response.start":
                MutableHeaders(scope=message).update(HEADERS)
            await send(message)

        request = Request(scope, receive)
        category = AUTH_PATHS.get(path.rstrip("/"))
        if category and request.method == "POST":
            wait = request.app.state.limits.retry_after(category, client_host(request))
            if wait:
                response = JSONResponse({"detail": "Too many requests"}, 429,
                                        headers={"Retry-After": str(wait)})
                return await response(scope, receive, secured)

        # Bound the actual stream before FastAPI decodes JSON, including chunked bodies.
        length = request.headers.get("content-length")
        if length is not None and (not length.isdecimal() or len(length) > 19):
            return await JSONResponse({"detail": "Invalid request size"}, 400)(scope, receive, secured)
        too_large = JSONResponse({"detail": "Request body too large"}, 413)
        if length and int(length) > MAX_BODY:
            return await too_large(scope, receive, secured)

        body = bytearray()
        while True:
            message = await receive()
            if message["type"] == "http.disconnect":
                return
            chunk = message.get("body", b"")
            if len(body) + len(chunk) > MAX_BODY:
                return await too_large(scope, receive, secured)
            body.extend(chunk)
            if not message.get("more_body"):
                break

        async def replay():
            nonlocal body
            if body is None:
                return await receive()
            data, body = bytes(body), None
            return {"type": "http.request", "body": data}

        await self.app(scope, replay, secured)
