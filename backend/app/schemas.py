"""Pydantic request and response schemas for AI SUPER API v1."""
from __future__ import annotations

from datetime import datetime
from typing import Any, Optional

from pydantic import BaseModel, Field


class ChatCreateRequest(BaseModel):
    title: str = Field(default="New Conversation", max_length=240)
    model_id: str = Field(default="gemini-2.5-flash", max_length=120)
    project_id: Optional[str] = None


class ChatUpdateRequest(BaseModel):
    title: Optional[str] = Field(default=None, max_length=240)
    model_id: Optional[str] = Field(default=None, max_length=120)
    is_pinned: Optional[bool] = None
    project_id: Optional[str] = None


class MessageCreateRequest(BaseModel):
    role: str = Field(default="user", pattern="^(user|assistant|system)$")
    content: str = Field(..., min_length=1, max_length=100000)
    model_id: str = Field(default="", max_length=120)
    tokens_in: int = Field(default=0, ge=0)
    tokens_out: int = Field(default=0, ge=0)


class MessageFeedbackRequest(BaseModel):
    feedback: Optional[str] = Field(default=None, pattern="^(up|down)$")


class ProjectCreateRequest(BaseModel):
    name: str = Field(..., min_length=1, max_length=160)
    description: str = Field(default="", max_length=2000)
    instructions: str = Field(default="", max_length=16000)
    color_hex: str = Field(default="#3B82F6", max_length=16)


class ProjectUpdateRequest(BaseModel):
    name: Optional[str] = Field(default=None, min_length=1, max_length=160)
    description: Optional[str] = Field(default=None, max_length=2000)
    instructions: Optional[str] = Field(default=None, max_length=16000)
    color_hex: Optional[str] = Field(default=None, max_length=16)


class PreferencesUpdateRequest(BaseModel):
    theme_mode: Optional[str] = Field(default=None, pattern="^(dark|light|system)$")
    accent_color: Optional[str] = Field(default=None, max_length=16)
    language: Optional[str] = Field(default=None, max_length=16)
    voice_name: Optional[str] = Field(default=None, max_length=48)
    custom_instructions: Optional[str] = Field(default=None, max_length=8000)
    memory_enabled: Optional[bool] = None
    compact_mode: Optional[bool] = None


class AIGenerateRequest(BaseModel):
    prompt: str = Field(..., min_length=1, max_length=100000)
    system_prompt: str = Field(
        default="You are AI SUPER, an intelligent, concise, accurate AI assistant.",
        max_length=16000,
    )
    conversation_id: Optional[str] = None
    model_id: Optional[str] = None
    fallback_model_id: Optional[str] = None
    temperature: float = Field(default=0.7, ge=0.0, le=2.0)
    max_tokens: int = Field(default=2048, ge=1, le=32768)
    history: list[dict[str, str]] = Field(default_factory=list)


class ImageGenerateRequest(BaseModel):
    prompt: str = Field(..., min_length=1, max_length=4000)
    aspect_ratio: str = Field(default="1:1", pattern="^(1:1|16:9|9:16|4:3|3:4)$")
    resolution: str = Field(default="1024x1024", max_length=32)
    style: str = Field(default="vivid", max_length=64)


class ResearchRequest(BaseModel):
    query: str = Field(..., min_length=2, max_length=4000)
    depth: str = Field(default="standard", pattern="^(quick|standard|deep)$")
    model_id: Optional[str] = None


class AgentExecuteRequest(BaseModel):
    agent_id: str = Field(..., max_length=48)
    task: str = Field(..., min_length=2, max_length=16000)
    model_id: Optional[str] = None
    approved_sensitive: bool = False
    max_steps: int = Field(default=6, ge=1, le=20)


class VoiceSessionCreateRequest(BaseModel):
    voice_name: str = Field(default="Nova", max_length=48)
    model_id: str = Field(default="gemini-2.5-flash", max_length=120)
    vad_enabled: bool = True


class ChunkInitRequest(BaseModel):
    filename: str = Field(..., min_length=1, max_length=255)
    total_size: int = Field(..., ge=1)
    total_chunks: int = Field(..., ge=1, le=2048)
    mime_type: str = Field(default="application/octet-stream", max_length=120)


class AdminProviderPatchRequest(BaseModel):
    is_enabled: Optional[bool] = None
    base_url: Optional[str] = Field(default=None, max_length=255)


class AdminModelPatchRequest(BaseModel):
    is_enabled: Optional[bool] = None
    is_default: Optional[bool] = None


class AdminRateLimitRequest(BaseModel):
    rpm_general: int = Field(..., ge=10, le=10000)
    rpm_ai: int = Field(..., ge=5, le=2000)


class ChatOut(BaseModel):
    id: str
    project_id: Optional[str]
    title: str
    model_id: str
    is_pinned: bool
    created_at: datetime
    updated_at: datetime


class MessageOut(BaseModel):
    id: str
    conversation_id: str
    role: str
    content: str
    model_id: str
    tokens_in: int
    tokens_out: int
    feedback: Optional[str]
    metadata: dict[str, Any] = Field(default_factory=dict)
    created_at: datetime
