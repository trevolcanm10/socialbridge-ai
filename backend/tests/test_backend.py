import os
import subprocess
import sys
from pathlib import Path

from fastapi.testclient import TestClient
from sqlalchemy.engine import make_url

from core.config import resolve_database_url
from main import app

BACKEND_ROOT = Path(__file__).resolve().parents[1]


def test_health():
    with TestClient(app) as client:
        response = client.get("/api/v1/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_migrations(tmp_path, monkeypatch):
    database = tmp_path / "test.db"
    monkeypatch.setenv("DATABASE_URL", f"sqlite:///{database.as_posix()}")
    for args in [("upgrade", "head"), ("check",), ("downgrade", "base")]:
        subprocess.run(
            [sys.executable, "-m", "alembic", *args],
            cwd=BACKEND_ROOT,
            check=True,
        )
    assert database.is_file()


def test_relative_sqlite_url_resolves_against_backend():
    resolved = resolve_database_url("sqlite:///./socialbridge.db")
    assert Path(make_url(resolved).database).resolve() == (
        BACKEND_ROOT / "socialbridge.db"
    ).resolve()


def test_absolute_memory_and_external_urls_are_preserved():
    for raw in (
        "sqlite:////data/socialbridge.db",
        "sqlite:///C:/data/socialbridge.db",
        "sqlite:///:memory:",
        "sqlite://",
        "postgresql://user@example.com/db",
    ):
        assert resolve_database_url(raw) == raw


def test_sqlite_url_is_cwd_independent():
    script = "from core.database import engine; print(engine.url.database)"
    env = os.environ.copy()
    env["DATABASE_URL"] = "sqlite:///./socialbridge.db"
    env["PYTHONPATH"] = str(BACKEND_ROOT)
    expected = (BACKEND_ROOT / "socialbridge.db").resolve()
    for cwd in (BACKEND_ROOT, BACKEND_ROOT.parent):
        result = subprocess.run(
            [sys.executable, "-c", script],
            cwd=cwd,
            env=env,
            check=True,
            capture_output=True,
            text=True,
        )
        assert Path(result.stdout.strip()).resolve() == expected
