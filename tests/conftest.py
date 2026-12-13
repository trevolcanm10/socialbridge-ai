import secrets

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from core.database import Base, get_db
from main import app


@pytest.fixture
def secret(monkeypatch):
    key = secrets.token_urlsafe(32)
    monkeypatch.setenv("JWT_SECRET", key)
    monkeypatch.setenv("JWT_EXPIRE_MINUTES", "5")
    return key


@pytest.fixture
def engine(tmp_path):
    engine = create_engine(f"sqlite:///{tmp_path.as_posix()}/identity.db")
    Base.metadata.create_all(engine)
    yield engine
    engine.dispose()


@pytest.fixture
def client(secret, engine):
    def session():
        with Session(engine) as db:
            yield db

    app.dependency_overrides[get_db] = session
    try:
        with TestClient(app) as client:
            yield client
    finally:
        app.dependency_overrides.pop(get_db)
