import os
from pathlib import Path

from dotenv import load_dotenv

load_dotenv(Path(__file__).resolve().parents[1] / ".env")
DATABASE_URL = os.getenv("DATABASE_URL", "sqlite:///./socialbridge.db")


def jwt_settings() -> tuple[str, int]:
    secret = os.getenv("JWT_SECRET", "").strip()
    minutes = int(os.getenv("JWT_EXPIRE_MINUTES", "30"))
    if len(secret.encode()) < 32 or not 1 <= minutes <= 1440:
        raise ValueError("Invalid JWT configuration")
    return secret, minutes
