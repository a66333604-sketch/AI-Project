from typing import Annotated

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from ..data.users import USERS_BY_EMAIL, USERS_BY_SUBJECT, DemoUser
from ..schemas.auth import LoginRequest, LoginResponse, UserResponse
from ..utils.security import (
    create_access_token,
    read_token_identity,
    verify_password,
)


bearer_scheme = HTTPBearer(bearerFormat="JWT")


def login(request: LoginRequest) -> LoginResponse:
    user = USERS_BY_EMAIL.get(request.email)
    if user is None or not verify_password(
        request.password.get_secret_value(), user.password_hash
    ):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password",
        )

    return LoginResponse(
        access_token=create_access_token(user.id, user.role),
        user=UserResponse.model_validate(user),
    )


def get_current_user(
    credentials: Annotated[
        HTTPAuthorizationCredentials, Depends(bearer_scheme)
    ],
) -> DemoUser:
    identity = read_token_identity(credentials.credentials)
    if identity is not None:
        subject, role = identity
        user = USERS_BY_SUBJECT.get(subject)
        if user is not None and user.role == role:
            return user
    raise HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Invalid or expired access token",
        headers={"WWW-Authenticate": "Bearer"},
    )


CurrentUser = Annotated[DemoUser, Depends(get_current_user)]


def require_doctor(user: CurrentUser) -> DemoUser:
    if user.role != "DOCTOR":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Doctor role required",
        )
    return user


DoctorUser = Annotated[DemoUser, Depends(require_doctor)]


def require_auditor(user: CurrentUser) -> DemoUser:
    if user.role != "AUDITOR":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Auditor role required",
        )
    return user


AuditorUser = Annotated[DemoUser, Depends(require_auditor)]
