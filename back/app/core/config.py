from functools import lru_cache
from pathlib import Path

from pydantic import Field, SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=Path(__file__).resolve().parents[2] / ".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_name: str = "Свежо API"
    database_url: str = "postgresql+asyncpg://svezho:svezho@localhost:5432/svezho"
    supabase_url: str = ""
    supabase_secret_key: SecretStr = SecretStr("")
    inventory_timezone: str = "Europe/Minsk"
    expiring_days: int = Field(default=3, ge=0, le=365)
    cors_origins: list[str] = ["http://localhost:3000", "https://nik1tosssa.github.io"]


@lru_cache
def get_settings() -> Settings:
    return Settings()
