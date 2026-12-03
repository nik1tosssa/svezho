from datetime import date, datetime
from decimal import Decimal
from typing import Annotated, Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, StringConstraints, model_validator

Name = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=200)]
Unit = Literal["pcs", "g", "kg", "ml"]
Quantity = Annotated[Decimal, Field(ge=0, max_digits=12, decimal_places=3)]
PositiveQuantity = Annotated[Decimal, Field(gt=0, max_digits=12, decimal_places=3)]
Status = Literal["fresh", "expiring", "expired", "no_expiry"]
Sort = Literal["expires_at", "-expires_at", "name", "-name", "created_at", "-created_at"]


class ProductCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")
    name: Name
    quantity: PositiveQuantity
    unit: Unit
    expires_at: date | None = None
    storage_zone_id: UUID | None = None

    @model_validator(mode="after")
    def whole_pieces(self):
        if self.unit == "pcs" and self.quantity != self.quantity.to_integral_value():
            raise ValueError("Количество штук должно быть целым")
        return self


class ProductUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")
    name: Name | None = None
    quantity: Quantity | None = None
    unit: Unit | None = None
    expires_at: date | None = None
    storage_zone_id: UUID | None = None

    @model_validator(mode="after")
    def check_fields(self):
        if not self.model_fields_set:
            raise ValueError("Укажите хотя бы одно поле")
        for field in ("name", "quantity", "unit"):
            if field in self.model_fields_set and getattr(self, field) is None:
                raise ValueError(f"{field} не может быть null")
        return self


class ProductRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: UUID
    name: str
    quantity: Decimal
    unit: Unit
    expires_at: date | None
    storage_zone_id: UUID | None
    created_at: datetime
    updated_at: datetime
    status: Status


class QuantityAction(BaseModel):
    model_config = ConfigDict(extra="forbid")
    quantity: PositiveQuantity
    note: str | None = Field(default=None, max_length=500)


class OperationRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: UUID
    product_id: UUID
    operation_type: Literal["add", "consume", "write_off", "move", "adjust"]
    quantity_before: Decimal
    quantity_after: Decimal
    from_zone_id: UUID | None
    to_zone_id: UUID | None
    note: str | None
    created_at: datetime
