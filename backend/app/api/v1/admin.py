"""Separately protected Admin Dashboard API (X-Admin-Key, fail-closed)."""
from __future__ import annotations

import json
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import desc, func
from sqlalchemy.orm import Session

from app.core.security import rate_limiter, verify_admin_key
from app.db.database import get_db
from app.db.models import (
    AIModel,
    AIProvider,
    AgentRun,
    AnonymousProfile,
    Attachment,
    AuditLog,
    Conversation,
    Message,
    Project,
    UsageRecord,
)
from app.db.seed import is_provider_configured
from app.schemas import AdminModelPatchRequest, AdminProviderPatchRequest, AdminRateLimitRequest

admin_router = APIRouter(prefix="/admin", tags=["Admin"], dependencies=[Depends(verify_admin_key)])


@admin_router.get("/health")
def admin_health(db: Session = Depends(get_db)) -> dict:
    return {
        "status": "ok",
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "rate_limits": {
            "rpm_general": rate_limiter.rpm_general,
            "rpm_ai": rate_limiter.rpm_ai,
        },
        "storage_bytes": int(db.query(func.coalesce(func.sum(Attachment.size_bytes), 0)).scalar() or 0),
        "providers": [
            {"id": p.id, "enabled": p.is_enabled, "configured": is_provider_configured(p.id)}
            for p in db.query(AIProvider).all()
        ],
    }


@admin_router.get("/analytics")
def admin_analytics(db: Session = Depends(get_db)) -> dict:
    return {
        "anonymous_profiles": db.query(AnonymousProfile).count(),
        "projects": db.query(Project).count(),
        "conversations": db.query(Conversation).count(),
        "messages": db.query(Message).count(),
        "attachments": db.query(Attachment).count(),
        "agent_runs": db.query(AgentRun).count(),
        "usage_records": db.query(UsageRecord).count(),
        "tokens_in_total": int(db.query(func.coalesce(func.sum(UsageRecord.tokens_in), 0)).scalar() or 0),
        "tokens_out_total": int(db.query(func.coalesce(func.sum(UsageRecord.tokens_out), 0)).scalar() or 0),
    }


@admin_router.get("/audit-logs")
def admin_audit_logs(db: Session = Depends(get_db)) -> dict:
    logs = db.query(AuditLog).order_by(desc(AuditLog.created_at)).limit(100).all()
    return {
        "audit_logs": [
            {
                "id": l.id,
                "actor_type": l.actor_type,
                "actor_id": l.actor_id,
                "action": l.action,
                "resource_type": l.resource_type,
                "resource_id": l.resource_id,
                "details": json.loads(l.details_json or "{}"),
                "created_at": l.created_at.isoformat(),
            }
            for l in logs
        ]
    }


@admin_router.patch("/providers/{provider_id}")
def admin_update_provider(
    provider_id: str,
    body: AdminProviderPatchRequest,
    db: Session = Depends(get_db),
) -> dict:
    p = db.get(AIProvider, provider_id)
    if not p:
        raise HTTPException(status_code=404, detail="Provider not found.")
    for k, v in body.model_dump(exclude_none=True).items():
        setattr(p, k, v)
    db.commit()
    return {"id": p.id, "is_enabled": p.is_enabled, "base_url": p.base_url}


@admin_router.patch("/models/{model_id}")
def admin_update_model(
    model_id: str,
    body: AdminModelPatchRequest,
    db: Session = Depends(get_db),
) -> dict:
    m = db.get(AIModel, model_id)
    if not m:
        raise HTTPException(status_code=404, detail="Model not found.")
    if body.is_default:
        db.query(AIModel).update({AIModel.is_default: False})
    for k, v in body.model_dump(exclude_none=True).items():
        setattr(m, k, v)
    db.commit()
    return {"id": m.id, "is_enabled": m.is_enabled, "is_default": m.is_default}


@admin_router.put("/rate-limit")
def admin_update_rate_limit(body: AdminRateLimitRequest) -> dict:
    rate_limiter.rpm_general = body.rpm_general
    rate_limiter.rpm_ai = body.rpm_ai
    return {"rpm_general": rate_limiter.rpm_general, "rpm_ai": rate_limiter.rpm_ai}
