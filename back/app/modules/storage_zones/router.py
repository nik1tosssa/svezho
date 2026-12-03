from uuid import UUID

from fastapi import APIRouter, Query, Response

from app.api.dependencies import DatabaseSession
from app.modules.storage_zones import service
from app.modules.storage_zones.schemas import ZoneRead, ZoneWrite
from app.modules.users.dependencies import CurrentUser

router = APIRouter(prefix="/storage-zones", tags=["storage_zones"])


@router.get("", response_model=list[ZoneRead])
async def list_zones(
    db: DatabaseSession,
    user: CurrentUser,
    limit: int = Query(100, ge=1, le=100),
    offset: int = Query(0, ge=0),
):
    return await service.list_zones(db, user.id, limit, offset)


@router.post("", response_model=ZoneRead, status_code=201)
async def create_zone(data: ZoneWrite, db: DatabaseSession, user: CurrentUser):
    return await service.create_zone(db, user.id, data)


@router.get("/{zone_id}", response_model=ZoneRead)
async def get_zone(zone_id: UUID, db: DatabaseSession, user: CurrentUser):
    return await service.get_zone(db, user.id, zone_id)


@router.patch("/{zone_id}", response_model=ZoneRead)
async def update_zone(zone_id: UUID, data: ZoneWrite, db: DatabaseSession, user: CurrentUser):
    return await service.update_zone(db, user.id, zone_id, data)


@router.delete("/{zone_id}", status_code=204)
async def delete_zone(zone_id: UUID, db: DatabaseSession, user: CurrentUser):
    await service.delete_zone(db, user.id, zone_id)
    return Response(status_code=204)
