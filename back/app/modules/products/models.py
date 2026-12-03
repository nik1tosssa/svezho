import uuid
from datetime import date, datetime
from decimal import Decimal

from sqlalchemy import (
    CheckConstraint,
    Date,
    DateTime,
    ForeignKey,
    ForeignKeyConstraint,
    Index,
    Numeric,
    String,
    UniqueConstraint,
    func,
)
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class Product(Base):
    __tablename__ = "products"
    __table_args__ = (
        UniqueConstraint("id", "owner_id"),
        ForeignKeyConstraint(
            ["storage_zone_id", "owner_id"],
            ["storage_zones.id", "storage_zones.owner_id"],
            name="fk_products_zone_owner",
        ),
        CheckConstraint("quantity >= 0", name="quantity_nonnegative"),
        CheckConstraint("unit IN ('pcs', 'g', 'kg', 'ml')", name="unit_allowed"),
        CheckConstraint("unit != 'pcs' OR quantity = trunc(quantity)", name="whole_pieces"),
        CheckConstraint("length(trim(name)) > 0", name="name_not_blank"),
        Index("ix_products_owner_expiry", "owner_id", "expires_at"),
        Index("ix_products_zone_owner", "storage_zone_id", "owner_id"),
    )

    id: Mapped[uuid.UUID] = mapped_column(UUID, primary_key=True, default=uuid.uuid4)
    owner_id: Mapped[uuid.UUID] = mapped_column(
        UUID, ForeignKey("auth.users.id", ondelete="CASCADE"), index=True
    )
    storage_zone_id: Mapped[uuid.UUID | None] = mapped_column(UUID)
    name: Mapped[str] = mapped_column(String(200))
    quantity: Mapped[Decimal] = mapped_column(Numeric(12, 3))
    unit: Mapped[str] = mapped_column(String(10))
    expires_at: Mapped[date | None] = mapped_column(Date)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )


class ProductOperation(Base):
    __tablename__ = "product_operations"
    __table_args__ = (
        ForeignKeyConstraint(
            ["product_id", "owner_id"],
            ["products.id", "products.owner_id"],
            ondelete="CASCADE",
            name="fk_product_operations_product_owner",
        ),
        CheckConstraint(
            "operation_type IN ('add', 'consume', 'write_off', 'move', 'adjust')",
            name="type_allowed",
        ),
        CheckConstraint(
            "quantity_before >= 0 AND quantity_after >= 0", name="quantities_nonnegative"
        ),
        CheckConstraint(
            "(operation_type = 'add' AND quantity_before = 0 AND quantity_after > 0) OR "
            "(operation_type IN ('consume', 'write_off') AND quantity_after < quantity_before) OR "
            "(operation_type = 'move' AND quantity_after = quantity_before) OR "
            "(operation_type = 'adjust')",
            name="quantity_transition",
        ),
        Index("ix_product_operations_product_created", "product_id", "created_at"),
    )

    id: Mapped[uuid.UUID] = mapped_column(UUID, primary_key=True, default=uuid.uuid4)
    owner_id: Mapped[uuid.UUID] = mapped_column(
        UUID, ForeignKey("auth.users.id", ondelete="CASCADE"), index=True
    )
    product_id: Mapped[uuid.UUID] = mapped_column(UUID)
    operation_type: Mapped[str] = mapped_column(String(20))
    quantity_before: Mapped[Decimal] = mapped_column(Numeric(12, 3))
    quantity_after: Mapped[Decimal] = mapped_column(Numeric(12, 3))
    # Snapshot UUIDs intentionally have no FK: history survives deletion of empty zones.
    from_zone_id: Mapped[uuid.UUID | None] = mapped_column(UUID)
    to_zone_id: Mapped[uuid.UUID | None] = mapped_column(UUID)
    note: Mapped[str | None] = mapped_column(String(500))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
