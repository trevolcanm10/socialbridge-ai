import secrets
import time

import jwt
import pytest
from sqlalchemy import select
from sqlalchemy.orm import Session

from modules.identity.models import User

ROOT = "/api/v1/identity"
ACCOUNT = {"email": "Student@example.com", "password": "synthetic-only-pass"}


def me(client, token):
    return client.get(ROOT + "/me", headers={"Authorization": f"Bearer {token}"})


def test_register_login_and_duplicate(client, engine):
    response = client.post(ROOT + "/register", json=ACCOUNT)
    assert response.status_code == 201
    profile = response.json()
    assert profile == {"id": profile["id"], "email": "student@example.com", "is_demo": False}
    with Session(engine) as db:
        assert db.get(User, profile["id"]).password_hash.startswith("$argon2id$")
    lower = dict(ACCOUNT, email=profile["email"])
    assert client.post(ROOT + "/register", json=lower).status_code == 409
    login = client.post(ROOT + "/login", json=lower).json()
    assert login["expires_in"] == 300
    assert login["token_type"] == "bearer"
    assert me(client, login["access_token"]).json() == profile
    for change in [{"password": "wrong"}, {"email": "unknown@example.com"}]:
        assert client.post(ROOT + "/login", json=ACCOUNT | change).status_code == 401


def test_demo_isolation(client, engine):
    account = client.post(ROOT + "/register", json=ACCOUNT).json()
    tokens = [client.post(ROOT + "/demo").json()["access_token"] for _ in range(2)]
    first, second = [me(client, token).json() for token in tokens]
    assert len({account["id"], first["id"], second["id"]}) == 3
    for profile in (first, second):
        assert profile["is_demo"] and profile["email"] is None
    with Session(engine) as db:
        assert db.get(User, first["id"]).password_hash is None
        db.delete(db.get(User, first["id"]))
        db.commit()
    assert me(client, tokens[0]).status_code == 401
    assert me(client, tokens[1]).json() == second


def test_invalid_tokens(client, secret):
    token = client.post(ROOT + "/demo").json()["access_token"]
    claims = jwt.decode(token, secret, algorithms=["HS256"])
    assert claims["exp"] - claims["iat"] == 300
    assert client.get(ROOT + "/me").status_code == 401
    for invalid in [
        "malformed",
        jwt.encode(claims, secrets.token_urlsafe(32)),
        jwt.encode(dict(claims, exp=int(time.time()) - 1), secret),
        jwt.encode(dict(claims, sub="missing"), secret),
        jwt.encode({"sub": claims["sub"], "iat": claims["iat"]}, secret),
        jwt.encode(claims, "", algorithm="none"),
    ]:
        response = me(client, invalid)
        assert response.status_code == 401
        assert response.headers["www-authenticate"] == "Bearer"


def test_fail_closed(client, monkeypatch, engine):
    monkeypatch.delenv("JWT_SECRET")
    assert client.post(ROOT + "/demo").status_code == 503
    monkeypatch.setenv("JWT_SECRET", "short")
    assert client.post(ROOT + "/register", json=ACCOUNT).status_code == 503
    monkeypatch.setenv("JWT_SECRET", secrets.token_urlsafe(32))
    monkeypatch.setenv("JWT_EXPIRE_MINUTES", "0")
    assert client.post(ROOT + "/demo").status_code == 503
    with Session(engine) as db:
        assert db.scalar(select(User)) is None
    assert client.get("/api/v1/health").status_code == 200


def test_invalid_registration(client):
    for change in [{"password": "short"}, {"email": "invalid"}, {"is_demo": True}]:
        response = client.post(ROOT + "/register", json=ACCOUNT | change)
        assert response.status_code == 422
        assert ACCOUNT["password"] not in response.text


@pytest.mark.parametrize("endpoint", ["register", "login"])
def test_missing_email_never_echoes_password(client, endpoint):
    password = secrets.token_urlsafe(24)
    response = client.post(f"{ROOT}/{endpoint}", json={"password": password})
    assert response.status_code == 422
    assert password not in response.text
