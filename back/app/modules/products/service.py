from datetime import UTC, datetime, timedelta
from decimal import Decimal
from zoneinfo import ZoneInfo

from app.core.config import get_settings
from app.core.exceptions import DomainError
from app.modules.products import repository
from app.modules.products.models import Product, ProductOperation
from app.modules.products.schemas import OperationRead, ProductRead
from app.modules.storage_zones.service import require_zone


def today():
    return datetime.now(ZoneInfo(get_settings().inventory_timezone)).date()


def status_for(expires_at):
    if expires_at is None:
        return "no_expiry"
    current = today()
    if expires_at < current:
        return "expired"
    if expires_at <= current + timedelta(days=get_settings().expiring_days):
        return "expiring"
    return "fresh"


def response(product):
    return ProductRead.model_validate(
        {
            **{
                field: getattr(product, field)
                for field in ProductRead.model_fields
                if field != "status"
            },
            "status": status_for(product.expires_at),
        }
    )


async def require_product(session, owner_id, product_id, *, lock=False):
    product = await repository.get_product(session, owner_id, product_id, lock=lock)
    if product is None:
        raise DomainError(404, "Продукт не найден")
    return product


def record(session, product, kind, before, from_zone, note=None):
    session.add(
        ProductOperation(
            owner_id=product.owner_id,
            product_id=product.id,
            operation_type=kind,
            quantity_before=before,
            quantity_after=product.quantity,
            from_zone_id=from_zone,
            to_zone_id=product.storage_zone_id,
            note=note,
        )
    )


def check_pieces(unit, quantity):
    if unit == "pcs" and quantity != quantity.to_integral_value():
        raise DomainError(422, "Количество штук должно быть целым")


async def create_product(session, owner_id, data):
    async with session.begin():
        if data.storage_zone_id:
            await require_zone(session, owner_id, data.storage_zone_id, lock=True)
        product = Product(owner_id=owner_id, **data.model_dump())
        session.add(product)
        await session.flush()
        record(session, product, "add", Decimal(0), None)
        await session.flush()
        return response(product)


async def get_product(session, owner_id, product_id):
    async with session.begin():
        return response(await require_product(session, owner_id, product_id))


async def list_products(session, owner_id, **filters):
    async with session.begin():
        products = await repository.list_products(
            session,
            owner_id,
            today=today(),
            expiring_days=get_settings().expiring_days,
            **filters,
        )
        return [response(product) for product in products]


async def update_product(session, owner_id, product_id, data):
    async with session.begin():
        product = await require_product(session, owner_id, product_id, lock=True)
        values = data.model_dump(exclude_unset=True)
        # Units cannot change meaning for existing quantity/history. Create a new batch instead.
        if "unit" in values and values["unit"] != product.unit:
            raise DomainError(409, "Для другой единицы измерения создайте новую партию")
        check_pieces(product.unit, values.get("quantity", product.quantity))
        target = values.get("storage_zone_id")
        if target is not None:
            await require_zone(session, owner_id, target, lock=True)
        before, previous_zone = product.quantity, product.storage_zone_id
        for key, value in values.items():
            setattr(product, key, value)
        if before != product.quantity:
            # Keep moves separate from quantity corrections for a readable history.
            target_zone = product.storage_zone_id
            product.storage_zone_id = previous_zone
            record(session, product, "adjust", before, previous_zone)
            product.storage_zone_id = target_zone
        if previous_zone != product.storage_zone_id:
            record(session, product, "move", product.quantity, previous_zone)
        product.updated_at = datetime.now(UTC)
        await session.flush()
        return response(product)


async def change_quantity(session, owner_id, product_id, data, kind):
    async with session.begin():
        product = await require_product(session, owner_id, product_id, lock=True)
        check_pieces(product.unit, data.quantity)
        if data.quantity > product.quantity:
            raise DomainError(409, "Недостаточно продукта")
        before = product.quantity
        product.quantity -= data.quantity
        product.updated_at = datetime.now(UTC)
        record(session, product, kind, before, product.storage_zone_id, data.note)
        await session.flush()
        return response(product)


async def delete_product(session, owner_id, product_id):
    async with session.begin():
        await session.delete(await require_product(session, owner_id, product_id, lock=True))


async def list_operations(session, owner_id, product_id, limit, offset):
    async with session.begin():
        await require_product(session, owner_id, product_id)
        return [
            OperationRead.model_validate(op)
            for op in await repository.list_operations(
                session,
                owner_id,
                product_id,
                limit,
                offset,
            )
        ]
