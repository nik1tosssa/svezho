from datetime import timedelta

from sqlalchemy import select

from app.modules.products.models import Product, ProductOperation


def owned(owner_id):
    return select(Product).where(Product.owner_id == owner_id)


async def get_product(session, owner_id, product_id, *, lock=False):
    query = owned(owner_id).where(Product.id == product_id)
    if lock:
        query = query.with_for_update()
    return await session.scalar(query)


async def list_products(
    session,
    owner_id,
    *,
    search,
    storage_zone_id,
    status,
    sort,
    limit,
    offset,
    include_empty,
    today,
    expiring_days,
):
    query = owned(owner_id)
    if not include_empty:
        query = query.where(Product.quantity > 0)
    if search:
        query = query.where(Product.name.icontains(search, autoescape=True))
    if storage_zone_id:
        query = query.where(Product.storage_zone_id == storage_zone_id)
    soon = today + timedelta(days=expiring_days)
    if status == "expired":
        query = query.where(Product.expires_at < today)
    elif status == "expiring":
        query = query.where(Product.expires_at >= today, Product.expires_at <= soon)
    elif status == "fresh":
        query = query.where(Product.expires_at > soon)
    elif status == "no_expiry":
        query = query.where(Product.expires_at.is_(None))
    column = getattr(Product, sort.lstrip("-"))
    order = column.desc() if sort.startswith("-") else column.asc()
    return (
        await session.scalars(
            query.order_by(order.nulls_last(), Product.id).limit(limit).offset(offset)
        )
    ).all()


async def list_operations(session, owner_id, product_id, limit, offset):
    return (
        await session.scalars(
            select(ProductOperation)
            .where(
                ProductOperation.owner_id == owner_id,
                ProductOperation.product_id == product_id,
            )
            .order_by(ProductOperation.created_at.desc(), ProductOperation.id)
            .limit(limit)
            .offset(offset)
        )
    ).all()
