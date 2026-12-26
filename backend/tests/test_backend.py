import subprocess
import sys
from pathlib import Path

from fastapi.testclient import TestClient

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
