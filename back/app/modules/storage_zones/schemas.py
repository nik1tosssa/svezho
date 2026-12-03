from datetime import datetime
from typing import Annotated
from uuid import UUID

from pydantic import BaseModel, ConfigDict, StringConstraints

ZoneName = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=100)]


class ZoneWrite(BaseModel):
    model_config = ConfigDict(extra="forbid")
    name: ZoneName


class ZoneRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: UUID
    name: str
    created_at: datetime
    product_count: int = 0
