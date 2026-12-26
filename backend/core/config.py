import os
from pathlib import Path, PurePosixPath, PureWindowsPath

from dotenv import load_dotenv
from sqlalchemy.engine import make_url

BACKEND_ROOT = Path(__file__).resolve().parents[1]
load_dotenv(BACKEND_ROOT / ".env")


def resolve_database_url(raw_url: str) -> str:
    """Resolve relative SQLite paths against backend/ and preserve other URLs."""
    url = make_url(raw_url)
    database = url.database
    if url.get_backend_name() != "sqlite" or not database or database == ":memory:":
        return raw_url
    if database.startswith("file:"):
        return raw_url
    if PurePosixPath(database).is_absolute() or PureWindowsPath(database).is_absolute():
        return raw_url
    resolved = (BACKEND_ROOT / database).resolve()
    return url.set(database=resolved.as_posix()).render_as_string(hide_password=False)


DATABASE_URL = resolve_database_url(
    os.getenv("DATABASE_URL", "sqlite:///./socialbridge.db")
)


def jwt_settings() -> tuple[str, int]:
    secret = os.getenv("JWT_SECRET", "").strip()
    minutes = int(os.getenv("JWT_EXPIRE_MINUTES", "30"))
    if len(secret.encode()) < 32 or not 1 <= minutes <= 1440:
        raise ValueError("Invalid JWT configuration")
    return secret, minutes
