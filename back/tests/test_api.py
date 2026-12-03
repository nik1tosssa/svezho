import asyncio
import os
import uuid
from datetime import UTC, datetime, timedelta
from unittest.mock import patch

import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import ec
from fastapi import HTTPException
from fastapi.testclient import TestClient

from app.core.config import get_settings
from app.core.security import verify_token
from app.main import app
from app.modules.products.schemas import ProductCreate, ProductUpdate


def test_protected_routes_require_login():
    with TestClient(app) as client:
        for path in ("/users/me", "/products", "/storage-zones"):
            assert client.get("/api/v1" + path).status_code == 401
        assert client.get("/api/v1/health").status_code == 200
        assert client.get("/openapi.json").status_code == 200


def test_validation_rejects_bad_quantities_and_null_updates():
    for value in ("-1", "0", "1.5", "NaN", "0.0001"):
        with pytest.raises(ValueError):
            ProductCreate(name="Egg", quantity=value, unit="pcs")
    for data in ({}, {"name": None}, {"quantity": None}, {"owner_id": str(uuid.uuid4())}):
        with pytest.raises(ValueError):
            ProductUpdate(**data)
    assert ProductUpdate(storage_zone_id=None).model_fields_set == {"storage_zone_id"}


def test_real_jwt_signature_and_claims():
    private = ec.generate_private_key(ec.SECP256R1())
    other = ec.generate_private_key(ec.SECP256R1())
    settings = get_settings()
    now = datetime.now(UTC)
    payload = {
        "sub": str(uuid.uuid4()),
        "iss": "https://auth.example/auth/v1",
        "aud": "authenticated",
        "role": "authenticated",
        "iat": now,
        "exp": now + timedelta(minutes=5),
    }

    class Key:
        key = private.public_key()

    class Client:
        def get_signing_key_from_jwt(self, token):
            return Key()

    async def run():
        with (
            patch.object(settings, "supabase_url", "https://auth.example"),
            patch("app.core.security.jwks_client", return_value=Client()),
        ):
            token = jwt.encode(payload, private, algorithm="ES256")
            assert str((await verify_token(token)).id) == payload["sub"]
            for change in (
                {"aud": "other"},
                {"iss": "https://other.example"},
                {"exp": now - timedelta(seconds=1)},
                {"role": "service_role"},
            ):
                bad = jwt.encode({**payload, **change}, private, algorithm="ES256")
                with pytest.raises(HTTPException) as exc:
                    await verify_token(bad)
                assert exc.value.status_code == 401
            with pytest.raises(HTTPException):
                await verify_token(jwt.encode(payload, other, algorithm="ES256"))

    asyncio.run(run())


@pytest.mark.skipif(os.environ.get("RUN_DB_TESTS") != "1", reason="Explicit Supabase DB opt-in")
def test_inventory_http_scenarios():
    asyncio.run(inventory_scenarios())


async def inventory_scenarios():
    import importlib.util
    from pathlib import Path

    from alembic.migration import MigrationContext
    from alembic.operations import Operations
    from httpx import ASGITransport, AsyncClient
    from sqlalchemy import text
    from sqlalchemy.ext.asyncio import AsyncSession

    from app.db.session import engine, get_session
    from app.modules.users.dependencies import get_current_user
    from app.modules.users.schemas import UserRead

    schema = "api_test_" + uuid.uuid4().hex
    owner, other = uuid.uuid4(), uuid.uuid4()

    def setup(connection):
        connection.execute(text(f'CREATE SCHEMA "{schema}"'))
        connection.execute(text(f'SET LOCAL search_path TO "{schema}"'))
        spec = importlib.util.spec_from_file_location(
            "revision", Path("migrations/versions/0001_inventory.py")
        )
        revision = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(revision)
        with Operations.context(MigrationContext.configure(connection)):
            revision.upgrade()
        connection.execute(
            text("INSERT INTO auth.users (id) VALUES (:a), (:b)"), {"a": owner, "b": other}
        )

    active_user = owner

    async def user_dependency():
        return UserRead(id=active_user)

    try:
        async with engine.connect() as connection:
            transaction = await connection.begin()
            try:
                await connection.run_sync(setup)

                async def session_dependency():
                    async with AsyncSession(
                        bind=connection,
                        expire_on_commit=False,
                        join_transaction_mode="create_savepoint",
                    ) as session:
                        yield session

                app.dependency_overrides[get_session] = session_dependency
                app.dependency_overrides[get_current_user] = user_dependency
                async with AsyncClient(
                    transport=ASGITransport(app=app), base_url="http://test/api/v1"
                ) as client:

                    async def request(method, path, status=200, **kwargs):
                        result = await client.request(method, path, **kwargs)
                        assert result.status_code == status, (path, result.status_code)
                        return result.json() if status != 204 else None

                    zone = await request("POST", "/storage-zones", 201, json={"name": "Freezer"})
                    await request("POST", "/storage-zones", 409, json={"name": "Freezer"})
                    product = await request(
                        "POST",
                        "/products",
                        201,
                        json={
                            "name": "Milk",
                            "quantity": "2",
                            "unit": "pcs",
                            "storage_zone_id": zone["id"],
                            "expires_at": datetime.now(UTC).date().isoformat(),
                        },
                    )
                    pid = product["id"]
                    assert product["status"] == "expiring"
                    assert len(await request("GET", "/products?search=Milk&status=expiring")) == 1
                    assert (await request("GET", "/storage-zones"))[0]["product_count"] == 1
                    await request("DELETE", "/storage-zones/" + zone["id"], 409)
                    active_user = other
                    await request("GET", "/products/" + pid, 404)
                    await request("PATCH", "/products/" + pid, 404, json={"quantity": "0"})
                    await request("DELETE", "/products/" + pid, 404)
                    await request("GET", "/products/" + pid + "/operations", 404)
                    assert await request("GET", "/products") == []
                    await request(
                        "POST",
                        "/products",
                        404,
                        json={
                            "name": "Other milk",
                            "quantity": "1",
                            "unit": "pcs",
                            "storage_zone_id": zone["id"],
                        },
                    )
                    active_user = owner
                    await request("POST", f"/products/{pid}/consume", 409, json={"quantity": "3"})
                    await request("POST", f"/products/{pid}/consume", 422, json={"quantity": "0.5"})
                    result = await request(
                        "POST", f"/products/{pid}/consume", json={"quantity": "1"}
                    )
                    assert result["quantity"] == "1.000"
                    result = await request(
                        "PATCH", "/products/" + pid, json={"quantity": "3", "storage_zone_id": None}
                    )
                    assert result["quantity"] == "3" and result["storage_zone_id"] is None
                    await request("PATCH", "/products/" + pid, 409, json={"unit": "g"})
                    await request("DELETE", "/storage-zones/" + zone["id"], 204)
                    result = await request(
                        "POST",
                        f"/products/{pid}/write-off",
                        json={"quantity": "3", "note": "Spoiled"},
                    )
                    assert result["quantity"] == "0.000"
                    assert await request("GET", "/products") == []
                    assert len(await request("GET", "/products?include_empty=true")) == 1
                    ops = await request("GET", f"/products/{pid}/operations")
                    assert {op["operation_type"] for op in ops} == {
                        "add",
                        "consume",
                        "adjust",
                        "move",
                        "write_off",
                    }
                    await request("DELETE", "/products/" + pid, 204)
                    await request("GET", "/products/" + pid, 404)
            finally:
                app.dependency_overrides.clear()
                await transaction.rollback()
    finally:
        await engine.dispose()
