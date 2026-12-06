from datetime import UTC, datetime, timedelta

import jwt
from pwdlib import PasswordHash

from ..config import settings
from ..schemas.auth import UserRole


JWT_ALGORITHM = "HS256"
password_hasher = PasswordHash.recommended()


def verify_password(password: str, password_hash: str) -> bool:
    return password_hasher.verify(password, password_hash)


def create_access_token(user_id: int, role: UserRole) -> str:
    expires_at = datetime.now(UTC) + timedelta(
        minutes=settings.access_token_expire_minutes
    )
    return jwt.encode(
        {"sub": str(user_id), "exp": expires_at, "role": role},
        settings.jwt_secret,
        algorithm=JWT_ALGORITHM,
    )


def read_token_identity(token: str) -> tuple[str, UserRole] | None:
    try:
        payload = jwt.decode(
            token,
            settings.jwt_secret,
            algorithms=[JWT_ALGORITHM],
            options={"require": ["exp", "sub", "role"]},
        )
    except jwt.InvalidTokenError:
        return None
    role = payload["role"]
    if role not in ("DOCTOR", "AUDITOR"):
        return None
    return payload["sub"], role
