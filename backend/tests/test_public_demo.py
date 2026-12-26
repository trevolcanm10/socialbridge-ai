import time

import jwt
from sqlalchemy import select
from sqlalchemy.orm import Session

from core.public_demo import HEADERS, MAX_BODY, RateLimits
from modules.identity.cleanup import purge_expired
from modules.identity.models import User
from modules.inclusion.models import PrivateRequest, SelectedBarrier
from modules.planner.models import Activity
from modules.wellbeing.models import Assessment

ROOT = "/api/v1/identity/"


def test_auth_budgets_and_private_errors(client):
    limits = client.app.state.limits
    limits.budgets.update(auth=2, demo=1)
    for action in ("register", "login"):
        response = client.post(ROOT + action, json={"password": "private-marker"})
        assert response.status_code == 422
        assert "private-marker" not in response.text
    token = client.post(ROOT + "demo").json()["access_token"]
    for action in ("login", "register", "demo"):
        response = client.post(ROOT + action, headers={"X-Forwarded-For": "192.0.2.10"})
        assert response.status_code == 429
        assert 1 <= int(response.headers["retry-after"]) <= 60
        assert response.headers["cache-control"] == "no-store"
    assert client.get(ROOT + "me", headers={"Authorization": f"Bearer {token}"}).is_success
    assert client.get("/api/v1/health").is_success


def test_expiry_and_provider_limit(monkeypatch):
    limits = RateLimits()
    limits.budgets.update(gemini=1, provider=2)
    monkeypatch.setattr("core.public_demo.time.monotonic", lambda: 100)
    assert limits.retry_after("gemini", "a") == 0
    assert limits.retry_after("gemini", "a") == 60
    assert limits.retry_after("gemini", "b") == 0
    assert limits.retry_after("gemini", "c") == 60
    monkeypatch.setattr("core.public_demo.time.monotonic", lambda: 160)
    assert limits.retry_after("gemini", "c") == 0


def test_headers_and_body_limits(client):
    for response in (
        client.post(ROOT + "demo"),
        client.get(ROOT + "me"),
        client.get("/api/v1/planner/activities"),
        client.get("/api/v1/inclusion/requests"),
        client.get("/api/v1/wellbeing/history"),
        client.get("/api/v1/unknown"),
    ):
        for key, value in HEADERS.items():
            assert response.headers[key] == value
    large = b"x" * MAX_BODY
    for content in (large + b"!", iter([large, b"!"])):
        response = client.post(ROOT + "register", content=content)
        assert response.status_code == 413
        assert response.headers["cache-control"] == "no-store"
        assert "xxxx" not in response.text
    response = client.post(ROOT + "demo", content=large)
    assert response.status_code == 200


def test_expired_cleanup_is_atomic_and_owner_scoped(client, engine, secret):
    from datetime import date

    token = client.post(ROOT + "demo").json()["access_token"]
    claims = jwt.decode(token, secret, algorithms=["HS256"])
    now = int(time.time())
    with Session(engine) as db:
        active = db.get(User, claims["sub"])
        assert active.demo_expires_at == claims["exp"]
        expired = User(is_demo=True, demo_expires_at=now - 600)
        recent = User(is_demo=True, demo_expires_at=now - 10)
        unknown = User(is_demo=True)
        account = User(is_demo=False, email="fiction@example.com", password_hash="unused",
                       demo_expires_at=now - 600)
        db.add_all([expired, recent, unknown, account])
        db.flush()
        expired_id = expired.id
        keep = {active.id, recent.id, unknown.id, account.id}
        for owner in keep | {expired_id}:
            db.add_all([
                SelectedBarrier(user_id=owner, barrier_id="example"),
                PrivateRequest(user_id=owner, barrier_id="example", alternative_id="example", message="private"),
                Activity(user_id=owner, title="test", kind="exam", priority="low", completed=False,
                         due_date=date(2026, 12, 1)),
                Assessment(user_id=owner, catalog_version="test", indicators={}),
            ])
        db.commit()
        assert purge_expired(db) == 1
        db.rollback()
        assert db.get(User, expired_id) is not None
        assert db.scalar(select(Assessment).where(Assessment.user_id == expired_id)) is not None

    assert client.post(ROOT + "demo").status_code == 200
    with Session(engine) as db:
        assert db.get(User, expired_id) is None
        assert keep.issubset(set(db.scalars(select(User.id))))
        for model in (SelectedBarrier, PrivateRequest, Activity, Assessment):
            assert set(db.scalars(select(model.user_id))) == keep
        assert purge_expired(db) == 0
    assert client.get(ROOT + "me", headers={"Authorization": f"Bearer {token}"}).status_code == 200
