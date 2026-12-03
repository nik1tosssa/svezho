"""Create a confirmed demo Auth user and sample inventory. Run from back/."""

import asyncio
import json
import os
import secrets
from datetime import timedelta
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen
from uuid import UUID

from dotenv import dotenv_values
from sqlalchemy import select

from app.core.config import get_settings
from app.db.session import engine, session_factory
from app.modules.products.models import Product
from app.modules.products.schemas import ProductCreate
from app.modules.products.service import create_product, today
from app.modules.storage_zones.models import StorageZone
from app.modules.storage_zones.schemas import ZoneWrite
from app.modules.storage_zones.service import create_zone

EMAIL = "demo@svezho.example"
CREDENTIALS = Path(".demo-user.json")


def save_credentials(data):
    fd = os.open(CREDENTIALS, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as stream:
        json.dump(data, stream, indent=2)
        stream.write("\n")
    CREDENTIALS.chmod(0o600)


def ensure_user():
    env = dotenv_values(".env")
    key = os.environ.get("SUPABASE_SECRET_KEY") or env.get("SUPABASE_SECRET_KEY")
    if not key:
        raise RuntimeError("SUPABASE_SECRET_KEY is missing from .env")
    url = get_settings().supabase_url.rstrip("/")
    if not url.startswith("https://"):
        raise RuntimeError("SUPABASE_URL must use HTTPS")

    def api(method, path, body=None):
        request = Request(
            url + "/auth/v1/admin/" + path,
            data=json.dumps(body).encode() if body is not None else None,
            headers={
                "apikey": key,
                "Authorization": "Bearer " + key,
                "Content-Type": "application/json",
            },
            method=method,
        )
        try:
            with urlopen(request, timeout=20) as response:
                return json.load(response)
        except HTTPError as exc:
            raise RuntimeError(f"Supabase Auth returned HTTP {exc.code}") from None

    credentials = json.loads(CREDENTIALS.read_text()) if CREDENTIALS.exists() else None
    page = 1
    existing = None
    while True:
        users = api("GET", f"users?page={page}&per_page=100").get("users", [])
        existing = next((user for user in users if user.get("email") == EMAIL), None)
        if existing or len(users) < 100:
            break
        page += 1
    if existing:
        if not credentials or credentials.get("email") != EMAIL or not credentials.get("password"):
            raise RuntimeError("Demo email already exists; refusing to alter its credentials")
        if credentials.get("id") not in (None, existing["id"]):
            raise RuntimeError("Demo user ID mismatch")
        user = existing
    else:
        credentials = {"email": EMAIL, "password": secrets.token_urlsafe(24)}
        # Save before network mutation so a retry never loses the generated password.
        save_credentials(credentials)
        user = api(
            "POST",
            "users",
            {
                **credentials,
                "email_confirm": True,
                "user_metadata": {"display_name": "Тестовый пользователь"},
            },
        )
    credentials["id"] = user["id"]
    save_credentials(credentials)
    return UUID(user["id"])


async def seed_inventory(owner_id):
    zones = ["Морозилка", "Верхняя полка", "Средняя полка"]
    samples = [
        ("Морозилка", "Замороженные ягоды", "400", "g", 90),
        ("Морозилка", "Рыбное филе", "500", "g", -1),
        ("Верхняя полка", "Йогурт греческий", "2", "pcs", 1),
        ("Верхняя полка", "Творог фермерский", "350", "g", 3),
        ("Средняя полка", "Молоко", "1000", "ml", 5),
        ("Средняя полка", "Сыр", "300", "g", 14),
        ("Средняя полка", "Яйца", "10", "pcs", 21),
    ]
    try:
        async with session_factory() as session:
            zone_ids = {}
            for name in zones:
                async with session.begin():
                    zone = await session.scalar(
                        select(StorageZone).where(
                            StorageZone.owner_id == owner_id, StorageZone.name == name
                        )
                    )
                if zone is None:
                    zone = await create_zone(session, owner_id, ZoneWrite(name=name))
                zone_ids[name] = zone.id
            added = 0
            for zone_name, name, quantity, unit, days in samples:
                async with session.begin():
                    exists = await session.scalar(
                        select(Product.id).where(Product.owner_id == owner_id, Product.name == name)
                    )
                if exists:
                    continue
                await create_product(
                    session,
                    owner_id,
                    ProductCreate(
                        name=name,
                        quantity=quantity,
                        unit=unit,
                        storage_zone_id=zone_ids[zone_name],
                        expires_at=today() + timedelta(days=days),
                    ),
                )
                added += 1
        print(f"Demo inventory ready: {len(zones)} zones, {added} products added")
        print("Login credentials saved locally in back/.demo-user.json (not printed)")
    finally:
        await engine.dispose()


def main():
    try:
        owner_id = ensure_user()
        asyncio.run(seed_inventory(owner_id))
    except Exception as exc:
        # Do not print URLs, headers, server bodies or database connection parameters.
        print("SEED_FAILED:", type(exc).__name__)
        raise SystemExit(1) from None


if __name__ == "__main__":
    main()
