"""Model registry, including a reference to Supabase-managed auth.users."""

from sqlalchemy import Column, Table
from sqlalchemy.dialects.postgresql import UUID

from app.db.base import Base
from app.modules.products.models import Product, ProductOperation  # noqa: F401
from app.modules.storage_zones.models import StorageZone  # noqa: F401

# Reference only. Alembic must never create or modify Supabase Auth tables.
Table("users", Base.metadata, Column("id", UUID, primary_key=True), schema="auth")
