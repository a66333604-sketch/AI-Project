from typing import Literal

from pydantic import BaseModel, ConfigDict, SecretStr


UserRole = Literal["DOCTOR", "AUDITOR"]


class LoginRequest(BaseModel):
    email: str
    password: SecretStr


class UserResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    email: str
    role: UserRole


class LoginResponse(BaseModel):
    access_token: str
    token_type: Literal["bearer"] = "bearer"
    user: UserResponse
