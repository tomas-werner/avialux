from dataclasses import dataclass
import os


@dataclass(frozen=True)
class Settings:
    environment: str = "development"
    dev_auth: bool = False
    database_url: str = "sqlite:///./atlas_dev.db"
    allowed_origins: tuple[str, ...] = (
        "http://localhost:8080", "http://127.0.0.1:8080",
        "http://localhost:5173", "http://127.0.0.1:5173",
        "http://localhost:8000", "http://testserver",
    )
    session_hours: int = 8

    @classmethod
    def from_environment(cls) -> "Settings":
        defaults = cls()
        return cls(
            environment=os.getenv("ATLAS_ENV", "development"),
            dev_auth=os.getenv("ATLAS_DEV_AUTH", "false").lower() == "true",
            database_url=os.getenv("ATLAS_DATABASE_URL", defaults.database_url),
            allowed_origins=tuple(
                item.strip().rstrip("/")
                for item in os.getenv(
                    "ATLAS_ALLOWED_ORIGINS", ",".join(defaults.allowed_origins)
                ).split(",") if item.strip()
            ),
        )

    def validate(self) -> None:
        if self.environment not in {"development", "test", "production"}:
            raise RuntimeError("ATLAS_ENV must be development, test or production.")
        if self.environment == "production":
            raise RuntimeError(
                "Production authentication is not implemented. Refusing to start. "
                "ATLAS_DEV_AUTH is only permitted for development/test fixtures."
            )
        if self.session_hours <= 0:
            raise RuntimeError("Session lifetime must be positive.")

