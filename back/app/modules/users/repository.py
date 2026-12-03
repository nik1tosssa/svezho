from sqlalchemy import text


def login_email(login: str) -> str:
    return login.lower() + "@users.svezho.invalid"


async def login_exists(session, login: str) -> bool:
    return bool(
        await session.scalar(
            text("SELECT EXISTS(SELECT 1 FROM auth.users WHERE lower(email) = :email)"),
            {"email": login_email(login)},
        )
    )
