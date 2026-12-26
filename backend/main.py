from pathlib import Path

from fastapi import FastAPI, Request
from fastapi.exception_handlers import request_validation_exception_handler
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles

from api.router import router
from core.public_demo import HEADERS, ApiGuard, RateLimits

app = FastAPI(title="SocialBridge AI")
app.state.limits = RateLimits()
app.add_middleware(ApiGuard)
app.include_router(router)


class FlutterWeb(StaticFiles):
    async def get_response(self, path, scope):
        # Only client routes resolve to the shell. Missing assets and APIs stay 404.
        if path in {
            ".", "welcome", "sign-in", "create-account", "wellbeing", "planner",
            "inclusion", "inclusion/barriers", "inclusion/recommendations", "inclusion/requests",
        }:
            path = "index.html"
        response = await super().get_response(path, scope)
        response.headers["Cache-Control"] = "no-cache"
        return response


web_root = Path(__file__).parent / "public"
if (web_root / "index.html").is_file():
    app.mount("/", FlutterWeb(directory=web_root))


@app.exception_handler(Exception)
async def server_error(request: Request, exc: Exception):
    return JSONResponse({"detail": "Internal server error"}, status_code=500, headers=HEADERS)


@app.exception_handler(RequestValidationError)
async def validation_error(request: Request, exc: RequestValidationError):
    # Missing fields can cause the entire credentials payload to appear in errors.
    if request.url.path.startswith("/api/v1/identity/"):
        return JSONResponse(status_code=422, content={"detail": "Invalid identity request"})
    if request.url.path.startswith("/api/v1/inclusion/"):
        return JSONResponse(status_code=422, content={"detail": "Invalid inclusion request"})
    if request.url.path.startswith("/api/v1/planner/"):
        return JSONResponse(
            status_code=422, content={"detail": "Invalid planner request"},
            headers={"Cache-Control": "no-store"},
        )
    if request.url.path.startswith("/api/v1/wellbeing/"):
        return JSONResponse(
            status_code=422,
            content={"detail": "Invalid wellbeing request"},
            headers={"Cache-Control": "no-store"},
        )
    return await request_validation_exception_handler(request, exc)
