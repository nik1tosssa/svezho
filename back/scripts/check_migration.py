"""Run the initial migration and constraints in an isolated, rolled-back schema.

Usage: python -m scripts.check_migration
Requires a Supabase development database and schema creation permissions.
Never commits test records, including the two synthetic auth.users records.
"""

import asyncio
import importlib.util
import uuid
from pathlib import Path

from alembic.migration import MigrationContext
from alembic.operations import Operations
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError

from app.db.session import engine


def check(connection):
    schema = "migration_test_" + uuid.uuid4().hex
    connection.execute(text(f'CREATE SCHEMA "{schema}"'))
    connection.execute(text(f'SET LOCAL search_path TO "{schema}"'))
    spec = importlib.util.spec_from_file_location(
        "inventory_revision", Path("migrations/versions/0001_inventory.py")
    )
    revision = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(revision)
    context = MigrationContext.configure(connection)
    with Operations.context(context):
        revision.upgrade()
        for table in ("storage_zones", "products", "product_operations"):
            enabled = connection.scalar(
                text(
                    "SELECT relrowsecurity FROM pg_class c JOIN pg_namespace n "
                    "ON n.oid=c.relnamespace WHERE n.nspname=:schema AND c.relname=:table"
                ),
                {"schema": schema, "table": table},
            )
            assert enabled, table
            for role in ("anon", "authenticated"):
                assert not connection.scalar(
                    text("SELECT has_table_privilege(:role, :table, 'SELECT')"),
                    {"role": role, "table": f"{schema}.{table}"},
                )
        owner, other, zone, product = [uuid.uuid4() for _ in range(4)]
        connection.execute(
            text("INSERT INTO auth.users (id) VALUES (:id), (:other)"),
            {"id": owner, "other": other},
        )
        connection.execute(
            text("INSERT INTO storage_zones (id, owner_id, name) VALUES (:id, :owner, :name)"),
            {"id": zone, "owner": owner, "name": "Test zone"},
        )
        connection.execute(
            text(
                "INSERT INTO products (id, owner_id, storage_zone_id, name, quantity, unit) "
                "VALUES (:id, :owner, :zone, 'Milk', 2, 'pcs')"
            ),
            {"id": product, "owner": owner, "zone": zone},
        )

        def rejected(sql, params=None):
            savepoint = connection.begin_nested()
            try:
                connection.execute(text(sql), params or {})
            except IntegrityError:
                savepoint.rollback()
            else:
                savepoint.rollback()
                raise AssertionError("Expected constraint rejection")

        rejected("UPDATE products SET quantity=-1")
        rejected("UPDATE products SET quantity=1.5")
        rejected("UPDATE products SET unit='unknown'")
        rejected("UPDATE products SET name=' '")
        rejected("UPDATE products SET owner_id=:other", {"other": other})
        rejected("DELETE FROM storage_zones WHERE id=:id", {"id": zone})
        connection.execute(
            text(
                "INSERT INTO product_operations "
                "(id, owner_id, product_id, operation_type, quantity_before, quantity_after) "
                "VALUES (:id, :owner, :product, 'consume', 2, 1)"
            ),
            {"id": uuid.uuid4(), "owner": owner, "product": product},
        )
        rejected("UPDATE product_operations SET quantity_after=3")
        rejected("UPDATE product_operations SET owner_id=:other", {"other": other})
        connection.execute(text("DELETE FROM products WHERE id=:id"), {"id": product})
        assert connection.scalar(text("SELECT count(*) FROM product_operations")) == 0
        revision.downgrade()
        assert (
            connection.scalar(text("SELECT to_regclass(:name)"), {"name": f"{schema}.products"})
            is None
        )
        revision.upgrade()
    print("PASS: upgrade, downgrade, re-upgrade, RLS, ownership and quantity constraints")


async def main():
    try:
        async with asyncio.timeout(60):
            async with engine.connect() as connection:
                transaction = await connection.begin()
                try:
                    await connection.run_sync(check)
                finally:
                    await transaction.rollback()
        print("PASS: all test changes rolled back")
    except Exception as exc:
        print("FAILED:", type(exc).__name__)
        raise SystemExit(1) from None
    finally:
        await engine.dispose()


if __name__ == "__main__":
    asyncio.run(main())
