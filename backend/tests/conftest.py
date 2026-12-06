from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from dataclasses import replace

import httpx
import pytest

from app import main


app = main.app


@pytest.fixture(scope="session")
def anyio_backend() -> str:
    return "asyncio"


@pytest.fixture
def database_path(tmp_path, monkeypatch):
    path = tmp_path / "data" / "test.db"
    monkeypatch.setattr(main, "settings", replace(main.settings, database_path=path))
    return path


@pytest.fixture
def running_client(database_path):
    @asynccontextmanager
    async def open_client() -> AsyncIterator[httpx.AsyncClient]:
        async with app.router.lifespan_context(app), httpx.AsyncClient(
            transport=httpx.ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            yield client

    return open_client


@pytest.fixture
async def client(running_client) -> AsyncIterator[httpx.AsyncClient]:
    async with running_client() as client:
        yield client


@pytest.fixture(scope="session")
def demo_credentials() -> dict[str, dict[str, str]]:
    return {
        "DOCTOR": {"email": "doctor@demo.com", "password": "Doctor123!"},
        "AUDITOR": {"email": "auditor@demo.com", "password": "Auditor123!"},
    }


@pytest.fixture
async def logins(
    client: httpx.AsyncClient, demo_credentials: dict[str, dict[str, str]]
) -> dict[str, httpx.Response]:
    return {
        role: await client.post("/api/auth/login", json=credentials)
        for role, credentials in demo_credentials.items()
    }


@pytest.fixture
def auth_headers(
    logins: dict[str, httpx.Response],
) -> dict[str, dict[str, str]]:
    headers = {}
    for role, response in logins.items():
        assert response.status_code == 200
        headers[role] = {
            "Authorization": f"Bearer {response.json()['access_token']}"
        }
    return headers
