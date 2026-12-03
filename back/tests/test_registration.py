import asyncio
from unittest.mock import AsyncMock, patch
from uuid import uuid4

import pytest
from fastapi.testclient import TestClient

from app.core.exceptions import DomainError
from app.db.session import get_session
from app.main import app
from app.modules.users import service
from app.modules.users.schemas import AvailabilityRead, RegistrationRequest


def test_registration_validates_password_match_before_auth_request():
    async def run():
        data = RegistrationRequest(login="NewUser", password="simple", password_confirm="different")
        with patch.object(service, "create_auth_user", new_callable=AsyncMock) as create:
            with pytest.raises(DomainError) as error:
                await service.register(None, data)
            assert error.value.status_code == 422
            create.assert_not_awaited()

    asyncio.run(run())


def test_registration_normalizes_login_and_refuses_duplicates():
    async def run():
        data = RegistrationRequest(login=" NewUser ", password="demo", password_confirm="demo")
        assert data.login == "newuser"
        with (
            patch.object(service, "availability", new_callable=AsyncMock) as available,
            patch.object(service, "create_auth_user", new_callable=AsyncMock) as create,
        ):
            available.return_value = AvailabilityRead(login=data.login, available=False)
            with pytest.raises(DomainError) as error:
                await service.register(None, data)
            assert error.value.status_code == 409
            create.assert_not_awaited()
            available.return_value = AvailabilityRead(login=data.login, available=True)
            create.return_value = {"id": str(uuid4())}
            assert (await service.register(None, data)).login == "newuser"
            create.assert_awaited_once_with("newuser", "demo")

    asyncio.run(run())


def test_registration_routes_are_public_and_validation_does_not_echo_password():
    async def session():
        yield None

    app.dependency_overrides[get_session] = session
    try:
        with TestClient(app) as client:
            with patch.object(service, "availability", new_callable=AsyncMock) as available:
                available.return_value = AvailabilityRead(login="newuser", available=True)
                response = client.get("/api/v1/users/login-availability?login=NewUser")
                assert response.status_code == 200 and response.json()["available"]
            response = client.post(
                "/api/v1/users/register",
                json={
                    "login": "!",
                    "password": "never-echo-this",
                    "password_confirm": "other",
                },
            )
            assert response.status_code == 422
            assert "never-echo-this" not in response.text
            assert (
                client.post(
                    "/api/v1/users/register",
                    json={
                        "login": "newuser",
                        "password": "simple",
                        "password_confirm": "other",
                    },
                ).status_code
                == 422
            )
    finally:
        app.dependency_overrides.clear()
