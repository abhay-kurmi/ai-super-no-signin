"""AI SUPER FastAPI Application Entrypoint (No Sign-In Edition)."""
from __future__ import annotations

import uuid
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.api.v1.admin import admin_router
from app.api.v1.router import router as api_v1_router
from app.core.config import settings
from app.db.database import Base, SessionLocal, engine
from app.db.seed import seed_database


@asynccontextmanager
async def lifespan(_: FastAPI):
    settings.ensure_dirs()
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        seed_database(db)
    yield


app = FastAPI(
    title=settings.app_name,
    version=settings.app_version,
    description=(
        "Complete All-in-One AI Ecosystem — No Sign-In Edition. "
        "Zero login/signup/registration endpoints. Anonymous installation-scoped persistence, "
        "multi-provider AI model router, resumable 2 GB uploads, and isolated admin API."
    ),
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=False,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["Content-Type", "X-Installation-Id", "X-Admin-Key", "X-Request-Id"],
)


@app.middleware("http")
async def security_headers_and_request_id(request: Request, call_next):
    req_id = request.headers.get("X-Request-Id") or uuid.uuid4().hex
    response = await call_next(request)
    response.headers["X-Request-Id"] = req_id
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["X-Frame-Options"] = "DENY"
    response.headers["Referrer-Policy"] = "strict-origin-when-cross-origin"
    response.headers["Permissions-Policy"] = "camera=(), geolocation=()"
    return response


@app.exception_handler(Exception)
async def unhandled_exception_handler(_: Request, exc: Exception):
    return JSONResponse(
        status_code=500,
        content={"error": "INTERNAL_SERVER_ERROR", "message": "An unexpected error occurred."},
    )


app.include_router(api_v1_router, prefix=settings.api_prefix)
app.include_router(admin_router, prefix=settings.api_prefix)


@app.get("/")
def root() -> dict:
    return {
        "name": "AI SUPER",
        "tagline": "ONE APP. EVERY AI. UNLIMITED POSSIBILITIES.",
        "auth_required": False,
        "docs": "/docs",
        "api_base": settings.api_prefix,
    }
