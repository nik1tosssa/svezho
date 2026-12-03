from typing import Annotated
from uuid import UUID

from pydantic import BaseModel, ConfigDict, SecretStr, StringConstraints


class UserRead(BaseModel):
    id: UUID
    email: str | None = None


# Login is case-insensitive. Supabase stores passwords and unique identities.
Login = Annotated[
    str,
    StringConstraints(
        strip_whitespace=True,
        to_lower=True,
        min_length=3,
        max_length=32,
        pattern=r"^[a-zA-Z0-9][a-zA-Z0-9_.-]*$",
    ),
]


class RegistrationRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    login: Login
    password: SecretStr
    password_confirm: SecretStr


class AvailabilityRead(BaseModel):
    login: str
    available: bool


class RegistrationRead(BaseModel):
    id: UUID
    login: str
