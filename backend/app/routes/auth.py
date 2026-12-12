from typing import Annotated

from fastapi import APIRouter, Body

from ..schemas.auth import LoginRequest, LoginResponse, UserResponse
from ..services import auth


router = APIRouter(prefix="/api/auth", tags=["Authentication"])


@router.post("/login")
def login(
    request: Annotated[
        LoginRequest,
        Body(
            openapi_examples={
                "doctor": {
                    "summary": "Doctor demo account",
                    "value": {
                        "email": "doctor@demo.com",
                        "password": "Doctor123!",
                    },
                },
                "auditor": {
                    "summary": "Auditor demo account",
                    "value": {
                        "email": "auditor@demo.com",
                        "password": "Auditor123!",
                    },
                },
            },
        ),
    ],
) -> LoginResponse:
    return auth.login(request)


@router.get("/me")
def read_current_user(user: auth.CurrentUser) -> UserResponse:
    return UserResponse.model_validate(user)
