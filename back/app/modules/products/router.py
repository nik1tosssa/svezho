from uuid import UUID

from fastapi import APIRouter, Query, Response

from app.api.dependencies import DatabaseSession
from app.modules.products import service
from app.modules.products.schemas import (
    OperationRead,
    ProductCreate,
    ProductRead,
    ProductUpdate,
    QuantityAction,
    Sort,
    Status,
)
from app.modules.users.dependencies import CurrentUser

router = APIRouter(prefix="/products", tags=["products"])


@router.get("", response_model=list[ProductRead])
async def list_products(
    db: DatabaseSession,
    user: CurrentUser,
    search: str | None = Query(None, min_length=1, max_length=200),
    storage_zone_id: UUID | None = None,
    status: Status | None = None,
    sort: Sort = "expires_at",
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    include_empty: bool = False,
):
    return await service.list_products(
        db,
        user.id,
        search=search,
        storage_zone_id=storage_zone_id,
        status=status,
        sort=sort,
        limit=limit,
        offset=offset,
        include_empty=include_empty,
    )


@router.post("", response_model=ProductRead, status_code=201)
async def create_product(data: ProductCreate, db: DatabaseSession, user: CurrentUser):
    return await service.create_product(db, user.id, data)


@router.get("/{product_id}", response_model=ProductRead)
async def get_product(product_id: UUID, db: DatabaseSession, user: CurrentUser):
    return await service.get_product(db, user.id, product_id)


@router.patch("/{product_id}", response_model=ProductRead)
async def update_product(
    product_id: UUID, data: ProductUpdate, db: DatabaseSession, user: CurrentUser
):
    return await service.update_product(db, user.id, product_id, data)


@router.delete("/{product_id}", status_code=204)
async def delete_product(product_id: UUID, db: DatabaseSession, user: CurrentUser):
    await service.delete_product(db, user.id, product_id)
    return Response(status_code=204)


@router.post("/{product_id}/consume", response_model=ProductRead)
async def consume(product_id: UUID, data: QuantityAction, db: DatabaseSession, user: CurrentUser):
    return await service.change_quantity(db, user.id, product_id, data, "consume")


@router.post("/{product_id}/write-off", response_model=ProductRead)
async def write_off(product_id: UUID, data: QuantityAction, db: DatabaseSession, user: CurrentUser):
    return await service.change_quantity(db, user.id, product_id, data, "write_off")


@router.get("/{product_id}/operations", response_model=list[OperationRead])
async def operations(
    product_id: UUID,
    db: DatabaseSession,
    user: CurrentUser,
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
):
    return await service.list_operations(db, user.id, product_id, limit, offset)
