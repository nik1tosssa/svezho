from sqlalchemy import exists, select

from app.core.exceptions import DomainError
from app.modules.products.models import Product
from app.modules.storage_zones import repository
from app.modules.storage_zones.models import StorageZone
from app.modules.storage_zones.schemas import ZoneRead


def response(zone, count=0):
    return ZoneRead.model_validate(zone).model_copy(update={"product_count": count})


async def require_zone(session, owner_id, zone_id, *, lock=False):
    zone = await repository.get_zone(session, owner_id, zone_id, lock=lock)
    if zone is None:
        raise DomainError(404, "Зона не найдена")
    return zone


async def list_zones(session, owner_id, limit, offset):
    async with session.begin():
        return [
            response(zone, count)
            for zone, count in await repository.list_zones(session, owner_id, limit, offset)
        ]


async def get_zone(session, owner_id, zone_id):
    async with session.begin():
        zone = await require_zone(session, owner_id, zone_id)
        return response(zone, await repository.product_count(session, owner_id, zone_id))


async def create_zone(session, owner_id, data):
    async with session.begin():
        zone = StorageZone(owner_id=owner_id, name=data.name)
        session.add(zone)
        await session.flush()
        return response(zone)


async def update_zone(session, owner_id, zone_id, data):
    async with session.begin():
        zone = await require_zone(session, owner_id, zone_id, lock=True)
        zone.name = data.name
        await session.flush()
        return response(zone, await repository.product_count(session, owner_id, zone_id))


async def delete_zone(session, owner_id, zone_id):
    async with session.begin():
        zone = await require_zone(session, owner_id, zone_id, lock=True)
        occupied = await session.scalar(
            select(
                exists().where(
                    Product.owner_id == owner_id,
                    Product.storage_zone_id == zone_id,
                )
            )
        )
        if occupied:
            raise DomainError(409, "Сначала переместите или удалите записи продуктов из зоны")
        await session.delete(zone)
