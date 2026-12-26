from datetime import datetime, timezone
from typing import Annotated, Literal

import jwt
from argon2 import PasswordHasher, Type
from argon2.exceptions import VerifyMismatchError
from fastapi import APIRouter, Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pydantic import BaseModel, ConfigDict, EmailStr, SecretStr
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from core.config import jwt_settings
from core.database import get_db
from modules.identity.cleanup import purge_expired
from modules.identity.models import User

router = APIRouter(prefix="/identity", tags=["Identity"])
hasher = PasswordHasher(type=Type.ID)


class Credentials(BaseModel):
    model_config = ConfigDict(extra="forbid")
    email: EmailStr
    password: SecretStr


class Profile(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: str
    email: str | None
    is_demo: bool


class Token(BaseModel):
    access_token: str
    token_type: Literal["bearer"] = "bearer"
    expires_in: int


def settings() -> tuple[str, int]:
    try:
        return jwt_settings()
    except ValueError:
        raise HTTPException(503, "Identity is not configured") from None


DB = Annotated[Session, Depends(get_db)]
Settings = Annotated[tuple[str, int], Depends(settings)]
Bearer = Annotated[HTTPAuthorizationCredentials | None, Depends(HTTPBearer(auto_error=False))]


def issue_token(user: User, config: tuple[str, int]) -> Token:
    secret, minutes = config
    now = int(datetime.now(timezone.utc).timestamp())
    lifetime = minutes * 60
    claims = {"sub": user.id, "iat": now, "exp": now + lifetime}
    if user.is_demo:
        user.demo_expires_at = claims["exp"]
    return Token(access_token=jwt.encode(claims, secret, algorithm="HS256"), expires_in=lifetime)


def unauthorized() -> HTTPException:
    return HTTPException(401, "Invalid credentials", headers={"WWW-Authenticate": "Bearer"})


def current_user(db: DB, config: Settings, auth: Bearer) -> User:
    if not auth:
        raise unauthorized()
    try:
        claims = jwt.decode(
            auth.credentials, config[0], algorithms=["HS256"],
            options={"require": ["sub", "iat", "exp"]},
        )
    except (jwt.InvalidTokenError, TypeError, OverflowError, ValueError):
        raise unauthorized() from None
    user = db.get(User, claims["sub"])
    if user is None:
        raise unauthorized()
    return user


@router.post("/register", status_code=201, response_model=Profile, dependencies=[Depends(settings)])
def register(data: Credentials, db: DB):
    password = data.password.get_secret_value()
    if not 12 <= len(password) <= 128:
        raise HTTPException(422, "Password must contain 12 to 128 characters")
    user = User(email=data.email.casefold(), password_hash=hasher.hash(password))
    db.add(user)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(409, "Email already registered") from None
    return user


@router.post("/login")
def login(data: Credentials, db: DB, config: Settings) -> Token:
    user = db.scalar(select(User).where(User.email == data.email.casefold(), User.is_demo.is_(False)))
    password = data.password.get_secret_value()
    if len(password) > 128:
        raise unauthorized()
    if user is None:
        hasher.hash(password)
        raise unauthorized()
    try:
        hasher.verify(user.password_hash, password)
    except VerifyMismatchError:
        raise unauthorized() from None
    return issue_token(user, config)


@router.post("/demo")
def demo(db: DB, config: Settings) -> Token:
    user = User(is_demo=True)
    db.add(user)
    db.flush()
    token = issue_token(user, config)
    purge_expired(db)
    db.commit()
    return token


@router.get("/me", response_model=Profile)
def me(user: Annotated[User, Depends(current_user)]):
    return user
