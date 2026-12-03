from sqlalchemy import func, select

from app.modules.products.models import Product
from app.modules.storage_zones.models import StorageZone


async def get_zone(session, owner_id, zone_id, *, lock=False):
    query = select(StorageZone).where(StorageZone.id == zone_id, StorageZone.owner_id == owner_id)
    if lock:
        query = query.with_for_update()
    return await session.scalar(query)


async def list_zones(session, owner_id, limit, offset):
    count = (
        select(func.count(Product.id))
        .where(
            Product.storage_zone_id == StorageZone.id,
            Product.owner_id == owner_id,
            Product.quantity > 0,
        )
        .correlate(StorageZone)
        .scalar_subquery()
    )
    return (
        await session.execute(
            select(StorageZone, count.label("product_count"))
            .where(
                StorageZone.owner_id == owner_id,
            )
            .order_by(StorageZone.created_at, StorageZone.id)
            .limit(limit)
            .offset(offset)
        )
    ).all()


async def product_count(session, owner_id, zone_id):
    return await session.scalar(
        select(func.count(Product.id)).where(
            Product.owner_id == owner_id,
            Product.storage_zone_id == zone_id,
            Product.quantity > 0,
        )
    )
