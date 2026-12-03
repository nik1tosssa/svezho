import httpx

from app.core.config import get_settings
from app.core.exceptions import DomainError
from app.modules.users import repository
from app.modules.users.schemas import AvailabilityRead, RegistrationRead


async def availability(session, login):
    async with session.begin():
        exists = await repository.login_exists(session, login)
    return AvailabilityRead(login=login, available=not exists)


async def create_auth_user(login: str, password: str):
    settings = get_settings()
    key = settings.supabase_secret_key.get_secret_value()
    if not key or not settings.supabase_url.startswith("https://"):
        raise DomainError(503, "Регистрация временно недоступна")
    try:
        async with httpx.AsyncClient(timeout=20) as client:
            response = await client.post(
                settings.supabase_url.rstrip("/") + "/auth/v1/admin/users",
                headers={"apikey": key, "Authorization": "Bearer " + key},
                json={
                    "email": repository.login_email(login),
                    "password": password,
                    "email_confirm": True,
                    "user_metadata": {"display_name": login},
                },
            )
    except httpx.HTTPError:
        raise DomainError(503, "Сервис регистрации недоступен") from None
    if response.is_error:
        try:
            payload = response.json()
            code = payload.get("error_code") or payload.get("code")
            message = str(payload.get("msg", payload.get("message", ""))).lower()
        except ValueError:
            code = None
            message = ""
        if code in {"email_exists", "user_already_exists"}:
            raise DomainError(409, "Логин уже занят")
        if code == "weak_password" or (response.status_code == 422 and "password" in message):
            raise DomainError(422, "Supabase требует пароль минимум из 6 символов")
        raise DomainError(503, "Не удалось зарегистрировать пользователя")
    return response.json()


async def register(session, data):
    password = data.password.get_secret_value()
    if not password or password != data.password_confirm.get_secret_value():
        raise DomainError(422, "Пароли должны быть заполнены и совпадать")
    if len(password.encode("utf-8")) > 1024:
        raise DomainError(422, "Пароль слишком длинный")
    if not (await availability(session, data.login)).available:
        raise DomainError(409, "Логин уже занят")
    # Auth enforces identity uniqueness atomically, including concurrent registrations.
    user = await create_auth_user(data.login, password)
    return RegistrationRead(id=user["id"], login=data.login)
