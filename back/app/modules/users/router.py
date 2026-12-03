from fastapi import APIRouter

from app.api.dependencies import DatabaseSession
from app.modules.users import service
from app.modules.users.dependencies import CurrentUser
from app.modules.users.schemas import (
    AvailabilityRead,
    Login,
    RegistrationRead,
    RegistrationRequest,
    UserRead,
)

router = APIRouter(prefix="/users", tags=["users"])


@router.get("/me", response_model=UserRead)
async def me(user: CurrentUser):
    return user


@router.get("/login-availability", response_model=AvailabilityRead)
async def login_availability(login: Login, db: DatabaseSession):
    return await service.availability(db, login)


@router.post("/register", response_model=RegistrationRead, status_code=201)
async def register(data: RegistrationRequest, db: DatabaseSession):
    return await service.register(db, data)
