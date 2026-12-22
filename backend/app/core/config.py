"""AI SUPER backend configuration — zero secrets hardcoded."""
from __future__ import annotations

import os
from dataclasses import dataclass, field
from pathlib import Path


@dataclass
class Settings:
    app_name: str = "AI SUPER API"
    app_version: str = "1.0.0"
    api_prefix: str = "/api/v1"
    environment: str = field(default_factory=lambda: os.getenv("AI_SUPER_ENV", "development"))

    # Storage & Database
    database_url: str = field(
        default_factory=lambda: os.getenv(
            "DATABASE_URL",
            f"sqlite:///{Path(__file__).resolve().parents[2] / 'data' / 'ai_super.db'}",
        )
    )
    upload_dir: str = field(
        default_factory=lambda: os.getenv(
            "UPLOAD_DIR",
            str(Path(__file__).resolve().parents[2] / "data" / "uploads"),
        )
    )
    max_upload_bytes: int = field(
        default_factory=lambda: int(os.getenv("MAX_UPLOAD_BYTES", str(2 * 1024 * 1024 * 1024)))  # 2 GB
    )
    chunk_max_bytes: int = field(
        default_factory=lambda: int(os.getenv("CHUNK_MAX_BYTES", str(16 * 1024 * 1024)))  # 16 MB per chunk
    )

    # Admin key (completely independent of public no-sign-in app)
    admin_api_key: str = field(default_factory=lambda: os.getenv("ADMIN_API_KEY", ""))

    # Rate limits (anonymous installation-scoped security)
    rate_limit_requests_per_minute: int = field(
        default_factory=lambda: int(os.getenv("RATE_LIMIT_RPM", "120"))
    )
    ai_rate_limit_per_minute: int = field(
        default_factory=lambda: int(os.getenv("AI_RATE_LIMIT_RPM", "30"))
    )

    # CORS
    cors_origins: list[str] = field(
        default_factory=lambda: [
            o.strip()
            for o in os.getenv("CORS_ORIGINS", "http://localhost:3000,http://localhost:8080,http://127.0.0.1:8080").split(",")
            if o.strip()
        ]
    )

    # Server-side AI Provider Credentials (NEVER sent to frontend)
    openai_api_key: str = field(default_factory=lambda: os.getenv("OPENAI_API_KEY", ""))
    openai_base_url: str = field(
        default_factory=lambda: os.getenv("OPENAI_BASE_URL", "https://api.openai.com/v1")
    )
    gemini_api_key: str = field(default_factory=lambda: os.getenv("GEMINI_API_KEY", ""))
    gemini_base_url: str = field(
        default_factory=lambda: os.getenv(
            "GEMINI_BASE_URL", "https://generativelanguage.googleapis.com/v1beta"
        )
    )
    anthropic_api_key: str = field(default_factory=lambda: os.getenv("ANTHROPIC_API_KEY", ""))
    anthropic_base_url: str = field(
        default_factory=lambda: os.getenv("ANTHROPIC_BASE_URL", "https://api.anthropic.com/v1")
    )
    ollama_base_url: str = field(
        default_factory=lambda: os.getenv("OLLAMA_BASE_URL", "")
    )
    request_timeout_seconds: float = field(
        default_factory=lambda: float(os.getenv("AI_REQUEST_TIMEOUT", "60"))
    )

    # Usage plan display config (no forced sign-in)
    daily_free_limit: int = field(default_factory=lambda: int(os.getenv("DAILY_FREE_LIMIT", "100")))

    def ensure_dirs(self) -> None:
        Path(self.upload_dir).mkdir(parents=True, exist_ok=True)
        Path(self.upload_dir, "chunks").mkdir(parents=True, exist_ok=True)
        if self.database_url.startswith("sqlite:///"):
            db_path = Path(self.database_url.replace("sqlite:///", "", 1))
            db_path.parent.mkdir(parents=True, exist_ok=True)


settings = Settings()
