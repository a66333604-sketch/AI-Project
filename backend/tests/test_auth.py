from datetime import UTC, datetime, timedelta

import httpx
import jwt
import pytest

from app.config import settings


pytestmark = pytest.mark.anyio


@pytest.mark.parametrize(
    ("user_id", "name", "email", "role"),
    [
        (1, "Dr. Ahmed", "doctor@demo.com", "DOCTOR"),
        (2, "Demo Auditor", "auditor@demo.com", "AUDITOR"),
    ],
)
async def test_login_and_current_user(
    client, logins, user_id, name, email, role
):
    response = logins[role]
    assert response.status_code == 200
    data = response.json()
    expected_user = {"id": user_id, "name": name, "email": email, "role": role}
    assert data["token_type"] == "bearer"
    assert data["user"] == expected_user
    assert set(data) == {"access_token", "token_type", "user"}

    headers = {"Authorization": f"Bearer {data['access_token']}"}
    profile = await client.get("/api/auth/me", headers=headers)
    assert profile.status_code == 200
    assert profile.json() == expected_user


@pytest.mark.parametrize(
    ("email", "password"),
    [
        ("doctor@demo.com", "wrong-password"),
        ("unknown@demo.com", "Doctor123!"),
        ("patient@demo.com", "Patient123!"),
    ],
)
async def test_login_rejects_invalid_credentials(client, email, password):
    response = await client.post(
        "/api/auth/login", json={"email": email, "password": password}
    )
    assert response.status_code == 401
    assert response.json() == {"detail": "Invalid email or password"}


@pytest.mark.parametrize("headers", [{}, {"Authorization": "Bearer invalid"}])
async def test_current_user_rejects_missing_or_invalid_token(client, headers):
    response = await client.get("/api/auth/me", headers=headers)
    assert response.status_code == 401
    assert response.headers["WWW-Authenticate"] == "Bearer"


async def test_current_user_rejects_expired_token(client):
    token = jwt.encode(
        {
            "sub": "1",
            "role": "DOCTOR",
            "exp": datetime.now(UTC) - timedelta(minutes=5),
        },
        settings.jwt_secret,
        algorithm="HS256",
    )
    response = await client.get(
        "/api/auth/me", headers={"Authorization": f"Bearer {token}"}
    )
    assert response.status_code == 401
    assert response.headers["WWW-Authenticate"] == "Bearer"


@pytest.mark.parametrize(
    "identity",
    [
        {"sub": "2"},
        {"sub": "2", "role": "PATIENT"},
        {"sub": "2", "role": "DOCTOR"},
    ],
    ids=["legacy-subject-only", "legacy-patient-role", "role-mismatch"],
)
async def test_current_user_rejects_stale_identity(client, identity):
    token = jwt.encode(
        {**identity, "exp": datetime.now(UTC) + timedelta(minutes=5)},
        settings.jwt_secret,
        algorithm="HS256",
    )
    response = await client.get(
        "/api/auth/me", headers={"Authorization": f"Bearer {token}"}
    )
    assert response.status_code == 401
    assert response.headers["WWW-Authenticate"] == "Bearer"


async def test_swagger_documents_the_api(
    client: httpx.AsyncClient, demo_credentials: dict[str, dict[str, str]]
):
    docs = await client.get("/docs")
    assert docs.status_code == 200
    assert "Swagger UI" in docs.text and "/openapi.json" in docs.text

    openapi = await client.get("/openapi.json")
    assert openapi.status_code == 200
    schema = openapi.json()
    endpoints = {
        "/api/auth/login": ("post", "Authentication", False),
        "/api/auth/me": ("get", "Authentication", True),
        "/api/predict": ("post", "Prediction", True),
        "/api/assessments": ("get", "Assessments", True),
        "/api/assessments/{id}": ("get", "Assessments", True),
        "/api/model-info": ("get", "Model Insights", True),
        "/api/model-comparison": ("get", "Model Insights", True),
        "/api/audit-report": ("post", "Audit", True),
        "/api/health": ("get", "Health", False),
    }
    assert schema["components"]["securitySchemes"]["HTTPBearer"] == {
        "type": "http",
        "scheme": "bearer",
        "bearerFormat": "JWT",
    }
    paths = schema["paths"]
    assert set(paths) == set(endpoints)
    for path, (method, tag, protected) in endpoints.items():
        assert set(paths[path]) == {method}
        operation = paths[path][method]
        assert operation["tags"] == [tag]
        expected_security = [{"HTTPBearer": []}] if protected else []
        assert operation.get("security", []) == expected_security

    login_body = paths["/api/auth/login"]["post"]["requestBody"]
    examples = login_body["content"]["application/json"]["examples"]
    assert examples["doctor"]["value"] == demo_credentials["DOCTOR"]
    assert examples["auditor"]["value"] == demo_credentials["AUDITOR"]
    assert set(examples) == {"doctor", "auditor"}
    role_schema = schema["components"]["schemas"]["UserResponse"]["properties"]["role"]
    assert role_schema["enum"] == ["DOCTOR", "AUDITOR"]
    assert "403" in paths["/api/predict"]["post"]["responses"]
    audit_content = paths["/api/audit-report"]["post"]["responses"]["200"]["content"]
    assert audit_content == {
        "application/pdf": {"schema": {"type": "string", "format": "binary"}}
    }

    prediction_body = paths["/api/predict"]["post"]["requestBody"]
    prediction_media = prediction_body["content"]["application/json"]
    reference = prediction_media["schema"]["$ref"]
    schema_name = reference.rsplit("/", 1)[-1]
    request_schema = schema["components"]["schemas"][schema_name]
    example = request_schema["examples"][0]
    assert set(example) == set(request_schema["properties"])
    assert set(request_schema["required"]) == set(example)
    assert example["cp"] in (1, 2, 3, 4) and example["thal"] in (3, 6, 7)
