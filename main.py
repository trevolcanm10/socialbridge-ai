from fastapi import FastAPI, Request
from fastapi.exception_handlers import request_validation_exception_handler
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

from api.router import router

app = FastAPI(title="SocialBridge AI")
app.include_router(router)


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
