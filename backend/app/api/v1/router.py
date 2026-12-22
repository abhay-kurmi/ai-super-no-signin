"""AI SUPER public versioned API v1 — ZERO SIGN-IN REQUIRED.

No /login, /signup, /register, /otp, /oauth, or /token endpoints exist.
All user-facing workflows operate anonymously under X-Installation-Id.
"""
from __future__ import annotations

import json
import uuid
from datetime import datetime, timezone
from pathlib import Path
from typing import Optional

from fastapi import APIRouter, Depends, File, HTTPException, Query, Request, UploadFile, status
from fastapi.responses import StreamingResponse
from sqlalchemy import desc
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.security import (
    enforce_rate_limit,
    hash_ip,
    validate_installation_id,
    wrap_untrusted_context,
)
from app.db.database import get_db
from app.db.models import (
    AIModel,
    AIProvider,
    AgentDefinition,
    AgentRun,
    AnonymousProfile,
    Attachment,
    AuditLog,
    Conversation,
    Message,
    ModelSetting,
    Project,
    ProjectFile,
    UsageRecord,
    UserPreference,
)
from app.db.seed import is_provider_configured
from app.schemas import (
    AIGenerateRequest,
    AgentExecuteRequest,
    ChatCreateRequest,
    ChatUpdateRequest,
    ChunkInitRequest,
    ImageGenerateRequest,
    MessageCreateRequest,
    MessageFeedbackRequest,
    PreferencesUpdateRequest,
    ProjectCreateRequest,
    ProjectUpdateRequest,
    ResearchRequest,
    VoiceSessionCreateRequest,
)
from app.services.file_service import (
    finalize_chunked_upload,
    init_chunked_upload,
    save_single_upload,
    save_upload_chunk,
)
from app.services.model_router import model_router

router = APIRouter()

# Ephemeral in-memory voice sessions (use Redis in multi-node production)
VOICE_SESSIONS: dict[str, dict] = {}


def _ensure_profile(db: Session, installation_id: str) -> AnonymousProfile:
    profile = db.get(AnonymousProfile, installation_id)
    now = datetime.now(timezone.utc)
    today = now.strftime("%Y-%m-%d")
    if not profile:
        profile = AnonymousProfile(
            installation_id=installation_id,
            display_alias="Guest Explorer",
            plan_tier="free",
            daily_requests=0,
            last_request_date=today,
        )
        db.add(profile)
        db.add(UserPreference(installation_id=installation_id))
        db.add(ModelSetting(installation_id=installation_id))
        db.commit()
        db.refresh(profile)
    else:
        if profile.last_request_date != today:
            profile.daily_requests = 0
            profile.last_request_date = today
        profile.last_seen_at = now
        db.commit()
    return profile


def _audit(
    db: Session,
    installation_id: str,
    action: str,
    resource_type: str,
    resource_id: str,
    request: Request,
    details: dict | None = None,
) -> None:
    ip = request.client.host if request.client else "unknown"
    db.add(
        AuditLog(
            actor_type="anonymous",
            actor_id=installation_id,
            action=action,
            resource_type=resource_type,
            resource_id=resource_id,
            details_json=json.dumps(details or {}),
            ip_hash=hash_ip(ip),
        )
    )
    db.commit()


# ---------------------------------------------------------------------------
# Health & Anonymous Preferences
# ---------------------------------------------------------------------------
@router.get("/health", tags=["System"])
def health(db: Session = Depends(get_db)) -> dict:
    providers = db.query(AIProvider).all()
    configured_ids = [p.id for p in providers if is_provider_configured(p.id)]
    return {
        "status": "ok",
        "service": settings.app_name,
        "version": settings.app_version,
        "auth_required": False,
        "mode": "no-sign-in",
        "configured_providers": configured_ids,
        "total_providers": len(providers),
        "timestamp": datetime.now(timezone.utc).isoformat(),
    }


@router.get("/preferences", tags=["Personalization"])
def get_preferences(
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    profile = _ensure_profile(db, installation_id)
    prefs = db.get(UserPreference, installation_id)
    ms = db.get(ModelSetting, installation_id)
    return {
        "installation_id": installation_id,
        "plan_tier": profile.plan_tier,
        "daily_requests": profile.daily_requests,
        "daily_free_limit": settings.daily_free_limit,
        "theme_mode": prefs.theme_mode if prefs else "dark",
        "accent_color": prefs.accent_color if prefs else "#3B82F6",
        "language": prefs.language if prefs else "en",
        "voice_name": prefs.voice_name if prefs else "Nova",
        "custom_instructions": prefs.custom_instructions if prefs else "",
        "memory_enabled": prefs.memory_enabled if prefs else True,
        "compact_mode": prefs.compact_mode if prefs else False,
        "default_model_id": ms.default_model_id if ms else "gemini-2.5-flash",
        "fallback_model_id": ms.fallback_model_id if ms else "gpt-4o-mini",
    }


@router.put("/preferences", tags=["Personalization"])
def update_preferences(
    body: PreferencesUpdateRequest,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    _ensure_profile(db, installation_id)
    prefs = db.get(UserPreference, installation_id)
    if not prefs:
        prefs = UserPreference(installation_id=installation_id)
        db.add(prefs)
    for k, v in body.model_dump(exclude_none=True).items():
        setattr(prefs, k, v)
    db.commit()
    db.refresh(prefs)
    return {"updated": True, "theme_mode": prefs.theme_mode, "language": prefs.language}


@router.delete("/data", tags=["Privacy"])
def delete_my_anonymous_data(
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    files = db.query(Attachment).filter(Attachment.installation_id == installation_id).all()
    for f in files:
        Path(f.storage_path).unlink(missing_ok=True)
    profile = db.get(AnonymousProfile, installation_id)
    if profile:
        db.delete(profile)
        db.commit()
    _audit(db, installation_id, "anonymous.data_deleted", "profile", installation_id, request)
    return {"deleted": True, "installation_id": installation_id}


# ---------------------------------------------------------------------------
# Providers & Models
# ---------------------------------------------------------------------------
@router.get("/providers", tags=["Models"])
def list_providers(
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    providers = db.query(AIProvider).all()
    return {
        "providers": [
            {
                "id": p.id,
                "name": p.name,
                "is_enabled": p.is_enabled,
                "requires_key": p.requires_key,
                "configured": is_provider_configured(p.id),
                "env_key_name": p.env_key_name,
            }
            for p in providers
        ]
    }


@router.get("/providers/{provider_id}/models", tags=["Models"])
def list_provider_models(
    provider_id: str,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    provider = db.get(AIProvider, provider_id)
    if not provider:
        raise HTTPException(status_code=404, detail="Provider not found.")
    models = db.query(AIModel).filter(AIModel.provider_id == provider_id).all()
    configured = is_provider_configured(provider_id)
    return {
        "provider_id": provider_id,
        "configured": configured,
        "models": [_serialize_model(m, configured) for m in models],
    }


@router.get("/models", tags=["Models"])
def list_models(
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    models = db.query(AIModel).all()
    return {
        "models": [_serialize_model(m, is_provider_configured(m.provider_id)) for m in models]
    }


def _serialize_model(m: AIModel, configured: bool) -> dict:
    return {
        "id": m.id,
        "provider_id": m.provider_id,
        "display_name": m.display_name,
        "description": m.description,
        "context_window": m.context_window,
        "supports_vision": m.supports_vision,
        "supports_audio": m.supports_audio,
        "supports_video": m.supports_video,
        "supports_streaming": m.supports_streaming,
        "supports_tools": m.supports_tools,
        "is_default": m.is_default,
        "is_enabled": m.is_enabled,
        "available": m.is_enabled and configured,
        "status_label": "Ready" if (m.is_enabled and configured) else "API Key Required",
    }


# ---------------------------------------------------------------------------
# Conversations & Messages
# ---------------------------------------------------------------------------
@router.post("/chats", tags=["Conversations"], status_code=status.HTTP_201_CREATED)
def create_chat(
    body: ChatCreateRequest,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    _ensure_profile(db, installation_id)
    if body.project_id:
        proj = db.get(Project, body.project_id)
        if not proj or proj.installation_id != installation_id:
            raise HTTPException(status_code=404, detail="Project not found.")
    chat = Conversation(
        installation_id=installation_id,
        project_id=body.project_id,
        title=body.title.strip() or "New Conversation",
        model_id=body.model_id,
    )
    db.add(chat)
    db.commit()
    db.refresh(chat)
    return _serialize_chat(chat)


@router.get("/chats", tags=["Conversations"])
def list_chats(
    request: Request,
    project_id: Optional[str] = None,
    q: Optional[str] = None,
    pinned: Optional[bool] = None,
    limit: int = Query(default=50, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    _ensure_profile(db, installation_id)
    query = db.query(Conversation).filter(Conversation.installation_id == installation_id)
    if project_id:
        query = query.filter(Conversation.project_id == project_id)
    if pinned is not None:
        query = query.filter(Conversation.is_pinned.is_(pinned))
    if q:
        query = query.filter(Conversation.title.ilike(f"%{q.strip()}%"))
    total = query.count()
    items = (
        query.order_by(desc(Conversation.is_pinned), desc(Conversation.updated_at))
        .offset(offset)
        .limit(limit)
        .all()
    )
    return {"total": total, "limit": limit, "offset": offset, "chats": [_serialize_chat(c) for c in items]}


@router.get("/chats/{chat_id}", tags=["Conversations"])
def get_chat(
    chat_id: str,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    chat = _get_owned_chat(db, chat_id, installation_id)
    messages = (
        db.query(Message).filter(Message.conversation_id == chat.id).order_by(Message.created_at.asc()).all()
    )
    return {**_serialize_chat(chat), "messages": [_serialize_message(m) for m in messages]}


@router.patch("/chats/{chat_id}", tags=["Conversations"])
def update_chat(
    chat_id: str,
    body: ChatUpdateRequest,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    chat = _get_owned_chat(db, chat_id, installation_id)
    for k, v in body.model_dump(exclude_none=True).items():
        setattr(chat, k, v)
    chat.updated_at = datetime.now(timezone.utc)
    db.commit()
    db.refresh(chat)
    return _serialize_chat(chat)


@router.delete("/chats/{chat_id}", tags=["Conversations"])
def delete_chat(
    chat_id: str,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    chat = _get_owned_chat(db, chat_id, installation_id)
    db.delete(chat)
    db.commit()
    return {"deleted": True, "id": chat_id}


@router.post("/chats/{chat_id}/messages", tags=["Messages"], status_code=status.HTTP_201_CREATED)
def create_message(
    chat_id: str,
    body: MessageCreateRequest,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    chat = _get_owned_chat(db, chat_id, installation_id)
    msg = Message(
        conversation_id=chat.id,
        role=body.role,
        content=body.content,
        model_id=body.model_id or chat.model_id,
        tokens_in=body.tokens_in,
        tokens_out=body.tokens_out,
    )
    chat.updated_at = datetime.now(timezone.utc)
    db.add(msg)
    db.commit()
    db.refresh(msg)
    return _serialize_message(msg)


@router.get("/chats/{chat_id}/messages", tags=["Messages"])
def list_messages(
    chat_id: str,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    chat = _get_owned_chat(db, chat_id, installation_id)
    items = (
        db.query(Message).filter(Message.conversation_id == chat.id).order_by(Message.created_at.asc()).all()
    )
    return {"conversation_id": chat.id, "messages": [_serialize_message(m) for m in items]}


@router.post("/messages/{message_id}/feedback", tags=["Messages"])
def message_feedback(
    message_id: str,
    body: MessageFeedbackRequest,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    msg = db.get(Message, message_id)
    if not msg:
        raise HTTPException(status_code=404, detail="Message not found.")
    _get_owned_chat(db, msg.conversation_id, installation_id)
    msg.feedback = body.feedback
    db.commit()
    return {"id": msg.id, "feedback": msg.feedback}


def _get_owned_chat(db: Session, chat_id: str, installation_id: str) -> Conversation:
    chat = db.get(Conversation, chat_id)
    if not chat or chat.installation_id != installation_id:
        raise HTTPException(status_code=404, detail="Conversation not found.")
    return chat


def _serialize_chat(c: Conversation) -> dict:
    return {
        "id": c.id,
        "project_id": c.project_id,
        "title": c.title,
        "model_id": c.model_id,
        "is_pinned": c.is_pinned,
        "created_at": c.created_at.isoformat(),
        "updated_at": c.updated_at.isoformat(),
    }


def _serialize_message(m: Message) -> dict:
    return {
        "id": m.id,
        "conversation_id": m.conversation_id,
        "role": m.role,
        "content": m.content,
        "model_id": m.model_id,
        "tokens_in": m.tokens_in,
        "tokens_out": m.tokens_out,
        "feedback": m.feedback,
        "metadata": json.loads(m.metadata_json or "{}"),
        "created_at": m.created_at.isoformat(),
    }


# ---------------------------------------------------------------------------
# Projects
# ---------------------------------------------------------------------------
@router.post("/projects", tags=["Projects"], status_code=status.HTTP_201_CREATED)
def create_project(
    body: ProjectCreateRequest,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    _ensure_profile(db, installation_id)
    proj = Project(
        installation_id=installation_id,
        name=body.name.strip(),
        description=body.description,
        instructions=body.instructions,
        color_hex=body.color_hex,
    )
    db.add(proj)
    db.commit()
    db.refresh(proj)
    return _serialize_project(proj, 0, 0)


@router.get("/projects", tags=["Projects"])
def list_projects(
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    _ensure_profile(db, installation_id)
    items = (
        db.query(Project)
        .filter(Project.installation_id == installation_id)
        .order_by(desc(Project.updated_at))
        .all()
    )
    out = []
    for p in items:
        chat_cnt = db.query(Conversation).filter(Conversation.project_id == p.id).count()
        file_cnt = db.query(ProjectFile).filter(ProjectFile.project_id == p.id).count()
        out.append(_serialize_project(p, chat_cnt, file_cnt))
    return {"projects": out}


@router.get("/projects/{project_id}", tags=["Projects"])
def get_project(
    project_id: str,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    p = _get_owned_project(db, project_id, installation_id)
    chat_cnt = db.query(Conversation).filter(Conversation.project_id == p.id).count()
    file_cnt = db.query(ProjectFile).filter(ProjectFile.project_id == p.id).count()
    return _serialize_project(p, chat_cnt, file_cnt)


@router.patch("/projects/{project_id}", tags=["Projects"])
def update_project(
    project_id: str,
    body: ProjectUpdateRequest,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    p = _get_owned_project(db, project_id, installation_id)
    for k, v in body.model_dump(exclude_none=True).items():
        setattr(p, k, v)
    p.updated_at = datetime.now(timezone.utc)
    db.commit()
    db.refresh(p)
    chat_cnt = db.query(Conversation).filter(Conversation.project_id == p.id).count()
    file_cnt = db.query(ProjectFile).filter(ProjectFile.project_id == p.id).count()
    return _serialize_project(p, chat_cnt, file_cnt)


@router.delete("/projects/{project_id}", tags=["Projects"])
def delete_project(
    project_id: str,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    p = _get_owned_project(db, project_id, installation_id)
    db.delete(p)
    db.commit()
    return {"deleted": True, "id": project_id}


@router.get("/projects/{project_id}/export", tags=["Projects"])
def export_project(
    project_id: str,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    p = _get_owned_project(db, project_id, installation_id)
    chats = db.query(Conversation).filter(Conversation.project_id == p.id).all()
    return {
        "exported_at": datetime.now(timezone.utc).isoformat(),
        "project": _serialize_project(p, len(chats), 0),
        "conversations": [_serialize_chat(c) for c in chats],
    }


def _get_owned_project(db: Session, project_id: str, installation_id: str) -> Project:
    p = db.get(Project, project_id)
    if not p or p.installation_id != installation_id:
        raise HTTPException(status_code=404, detail="Project not found.")
    return p


def _serialize_project(p: Project, chat_count: int, file_count: int) -> dict:
    return {
        "id": p.id,
        "name": p.name,
        "description": p.description,
        "instructions": p.instructions,
        "color_hex": p.color_hex,
        "conversation_count": chat_count,
        "file_count": file_count,
        "created_at": p.created_at.isoformat(),
        "updated_at": p.updated_at.isoformat(),
    }


# ---------------------------------------------------------------------------
# Files & Chunked Resumable Upload (up to 2 GB)
# ---------------------------------------------------------------------------
@router.post("/files/upload", tags=["Files"], status_code=status.HTTP_201_CREATED)
async def upload_file(
    request: Request,
    file: UploadFile = File(...),
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    _ensure_profile(db, installation_id)
    saved = await save_single_upload(file)
    record = Attachment(installation_id=installation_id, **saved)
    db.add(record)
    db.commit()
    db.refresh(record)
    return _serialize_file(record)


@router.post("/files/upload/init", tags=["Files"])
def upload_init(
    body: ChunkInitRequest,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    _ensure_profile(db, installation_id)
    return init_chunked_upload(
        installation_id=installation_id,
        filename=body.filename,
        total_size=body.total_size,
        total_chunks=body.total_chunks,
        mime_type=body.mime_type,
    )


@router.put("/files/upload/{upload_id}/chunk", tags=["Files"])
async def upload_chunk(
    upload_id: str,
    request: Request,
    index: int = Query(..., ge=0),
    chunk: UploadFile = File(...),
    installation_id: str = Depends(validate_installation_id),
) -> dict:
    enforce_rate_limit(request, installation_id)
    return await save_upload_chunk(upload_id, installation_id, index, chunk)


@router.post("/files/upload/{upload_id}/complete", tags=["Files"], status_code=status.HTTP_201_CREATED)
def upload_complete(
    upload_id: str,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    saved = finalize_chunked_upload(upload_id, installation_id)
    record = Attachment(installation_id=installation_id, **saved)
    db.add(record)
    db.commit()
    db.refresh(record)
    return _serialize_file(record)


@router.get("/files", tags=["Files"])
def list_files(
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    items = (
        db.query(Attachment)
        .filter(Attachment.installation_id == installation_id)
        .order_by(desc(Attachment.created_at))
        .all()
    )
    return {"files": [_serialize_file(f) for f in items]}


@router.get("/files/{file_id}", tags=["Files"])
def get_file(
    file_id: str,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    f = db.get(Attachment, file_id)
    if not f or f.installation_id != installation_id:
        raise HTTPException(status_code=404, detail="File not found.")
    return _serialize_file(f)


@router.delete("/files/{file_id}", tags=["Files"])
def delete_file(
    file_id: str,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    f = db.get(Attachment, file_id)
    if not f or f.installation_id != installation_id:
        raise HTTPException(status_code=404, detail="File not found.")
    Path(f.storage_path).unlink(missing_ok=True)
    db.delete(f)
    db.commit()
    return {"deleted": True, "id": file_id}


def _serialize_file(f: Attachment) -> dict:
    return {
        "id": f.id,
        "filename": f.filename,
        "mime_type": f.mime_type,
        "size_bytes": f.size_bytes,
        "sha256": f.sha256,
        "category": f.category,
        "status": f.status,
        "created_at": f.created_at.isoformat(),
    }


# ---------------------------------------------------------------------------
# AI Gateway, Streaming, Image, Research, Agents
# ---------------------------------------------------------------------------
@router.post("/ai/generate", tags=["AI"])
async def ai_generate(
    body: AIGenerateRequest,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id, is_ai=True)
    profile = _ensure_profile(db, installation_id)
    profile.daily_requests += 1
    db.commit()

    result = await model_router.generate(
        db=db,
        installation_id=installation_id,
        prompt=body.prompt,
        system_prompt=body.system_prompt,
        history=body.history,
        model_id=body.model_id,
        fallback_model_id=body.fallback_model_id,
        temperature=body.temperature,
        max_tokens=body.max_tokens,
    )
    return {
        "content": result.content,
        "provider_id": result.provider_id,
        "model_id": result.model_id,
        "tokens_in": result.tokens_in,
        "tokens_out": result.tokens_out,
        "latency_ms": result.latency_ms,
        "used_fallback": result.used_fallback,
    }


@router.post("/ai/stream", tags=["AI"])
async def ai_stream(
    body: AIGenerateRequest,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> StreamingResponse:
    enforce_rate_limit(request, installation_id, is_ai=True)
    profile = _ensure_profile(db, installation_id)
    profile.daily_requests += 1
    db.commit()

    return StreamingResponse(
        model_router.stream_sse(
            db=db,
            installation_id=installation_id,
            prompt=body.prompt,
            system_prompt=body.system_prompt,
            history=body.history,
            model_id=body.model_id,
            temperature=body.temperature,
            max_tokens=body.max_tokens,
        ),
        media_type="text/event-stream",
        headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"},
    )


@router.post("/ai/image/generate", tags=["AI"])
def ai_image_generate(
    body: ImageGenerateRequest,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id, is_ai=True)
    _ensure_profile(db, installation_id)
    if not (settings.openai_api_key or settings.gemini_api_key):
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail={
                "code": "IMAGE_PROVIDER_NOT_CONFIGURED",
                "message": "Image generation requires OPENAI_API_KEY or GEMINI_API_KEY configured on the server.",
            },
        )
    return {
        "status": "queued",
        "prompt": body.prompt,
        "aspect_ratio": body.aspect_ratio,
        "resolution": body.resolution,
        "style": body.style,
        "message": "Provider credentials detected; connect live image model adapter webhook for binary output.",
    }


@router.post("/ai/research", tags=["AI"])
async def ai_research(
    body: ResearchRequest,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id, is_ai=True)
    _ensure_profile(db, installation_id)
    safe_query = wrap_untrusted_context("research_query", body.query)
    result = await model_router.generate(
        db=db,
        installation_id=installation_id,
        prompt=f"Create a structured {body.depth} research brief answering:\n{safe_query}\nInclude: Executive Summary, Key Findings, Caveats, and Follow-Up Questions.",
        system_prompt="You are AI SUPER Research Workspace. Never fabricate URLs or unverified citations.",
        model_id=body.model_id,
    )
    return {
        "query": body.query,
        "depth": body.depth,
        "report": result.content,
        "model_id": result.model_id,
        "provider_id": result.provider_id,
        "citations": [],
    }


@router.get("/ai/agents", tags=["Agents"])
def list_agents(
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    agents = db.query(AgentDefinition).all()
    return {
        "agents": [
            {
                "id": a.id,
                "name": a.name,
                "category": a.category,
                "description": a.description,
                "allowed_tools": json.loads(a.allowed_tools_json or "[]"),
                "max_steps": a.max_steps,
                "requires_confirmation": a.requires_confirmation,
                "is_enabled": a.is_enabled,
            }
            for a in agents
        ]
    }


@router.post("/ai/agents/execute", tags=["Agents"])
async def execute_agent(
    body: AgentExecuteRequest,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id, is_ai=True)
    _ensure_profile(db, installation_id)
    agent = db.get(AgentDefinition, body.agent_id)
    if not agent or not agent.is_enabled:
        raise HTTPException(status_code=404, detail="Agent not found or disabled.")
    if agent.requires_confirmation and not body.approved_sensitive:
        return {
            "status": "confirmation_required",
            "agent_id": agent.id,
            "message": f"{agent.name} requires explicit confirmation before executing sensitive actions.",
            "allowed_tools": json.loads(agent.allowed_tools_json or "[]"),
        }

    steps = [
        {"step": 1, "action": "validate_permissions", "status": "ok"},
        {"step": 2, "action": "plan_task", "status": "ok"},
    ]
    safe_task = wrap_untrusted_context("agent_task", body.task)
    try:
        gen = await model_router.generate(
            db=db,
            installation_id=installation_id,
            prompt=safe_task,
            system_prompt=agent.system_prompt,
            model_id=body.model_id,
        )
        output = gen.content
        run_status = "completed"
        steps.append({"step": 3, "action": f"invoke_{gen.provider_id}", "status": "ok"})
    except HTTPException as exc:
        output = str(exc.detail)
        run_status = "provider_not_configured"
        steps.append({"step": 3, "action": "invoke_provider", "status": "unconfigured"})

    run = AgentRun(
        installation_id=installation_id,
        agent_id=agent.id,
        task=body.task,
        status=run_status,
        steps_json=json.dumps(steps),
        output=output,
        approved_sensitive=body.approved_sensitive,
        completed_at=datetime.now(timezone.utc),
    )
    db.add(run)
    db.commit()
    db.refresh(run)
    _audit(db, installation_id, "agent.executed", "agent_run", run.id, request, {"agent_id": agent.id})
    return {
        "run_id": run.id,
        "agent_id": agent.id,
        "status": run.status,
        "steps": steps,
        "output": run.output,
        "created_at": run.created_at.isoformat(),
    }


@router.get("/ai/agents/runs", tags=["Agents"])
def list_agent_runs(
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    runs = (
        db.query(AgentRun)
        .filter(AgentRun.installation_id == installation_id)
        .order_by(desc(AgentRun.created_at))
        .limit(50)
        .all()
    )
    return {
        "runs": [
            {
                "id": r.id,
                "agent_id": r.agent_id,
                "task": r.task,
                "status": r.status,
                "steps": json.loads(r.steps_json or "[]"),
                "output": r.output,
                "created_at": r.created_at.isoformat(),
            }
            for r in runs
        ]
    }


# ---------------------------------------------------------------------------
# Voice Sessions
# ---------------------------------------------------------------------------
@router.post("/voice/sessions", tags=["Voice"], status_code=status.HTTP_201_CREATED)
def create_voice_session(
    body: VoiceSessionCreateRequest,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
    db: Session = Depends(get_db),
) -> dict:
    enforce_rate_limit(request, installation_id)
    _ensure_profile(db, installation_id)
    sid = uuid.uuid4().hex
    live_ready = bool(settings.openai_api_key or settings.gemini_api_key)
    session = {
        "session_id": sid,
        "installation_id": installation_id,
        "voice_name": body.voice_name,
        "model_id": body.model_id,
        "vad_enabled": body.vad_enabled,
        "status": "ready" if live_ready else "requires_provider_key",
        "created_at": datetime.now(timezone.utc).isoformat(),
    }
    VOICE_SESSIONS[sid] = session
    return session


@router.get("/voice/sessions/{session_id}", tags=["Voice"])
def get_voice_session(
    session_id: str,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
) -> dict:
    enforce_rate_limit(request, installation_id)
    s = VOICE_SESSIONS.get(session_id)
    if not s or s["installation_id"] != installation_id:
        raise HTTPException(status_code=404, detail="Voice session not found.")
    return s


@router.delete("/voice/sessions/{session_id}", tags=["Voice"])
def delete_voice_session(
    session_id: str,
    request: Request,
    installation_id: str = Depends(validate_installation_id),
) -> dict:
    enforce_rate_limit(request, installation_id)
    s = VOICE_SESSIONS.get(session_id)
    if not s or s["installation_id"] != installation_id:
        raise HTTPException(status_code=404, detail="Voice session not found.")
    VOICE_SESSIONS.pop(session_id, None)
    return {"deleted": True, "session_id": session_id}
