"""Seed initial AI providers, models, and 8 specialized AI agents."""
from __future__ import annotations

import json

from sqlalchemy.orm import Session

from app.core.config import settings
from app.db.models import AIModel, AIProvider, AgentDefinition

DEFAULT_PROVIDERS = [
    {
        "id": "openai",
        "name": "OpenAI",
        "base_url": "https://api.openai.com/v1",
        "requires_key": True,
        "env_key_name": "OPENAI_API_KEY",
    },
    {
        "id": "gemini",
        "name": "Google Gemini",
        "base_url": "https://generativelanguage.googleapis.com/v1beta",
        "requires_key": True,
        "env_key_name": "GEMINI_API_KEY",
    },
    {
        "id": "anthropic",
        "name": "Anthropic Claude",
        "base_url": "https://api.anthropic.com/v1",
        "requires_key": True,
        "env_key_name": "ANTHROPIC_API_KEY",
    },
    {
        "id": "ollama",
        "name": "Ollama / Local OpenAI-Compatible",
        "base_url": "http://localhost:11434/v1",
        "requires_key": False,
        "env_key_name": "OLLAMA_BASE_URL",
    },
]

DEFAULT_MODELS = [
    {
        "id": "gemini-2.5-flash",
        "provider_id": "gemini",
        "display_name": "Gemini 2.5 Flash",
        "description": "Fast multimodal model for chat, files, images, video, and reasoning.",
        "context_window": 1000000,
        "supports_vision": True,
        "supports_audio": True,
        "supports_video": True,
        "supports_streaming": True,
        "supports_tools": True,
        "is_default": True,
    },
    {
        "id": "gemini-2.5-pro",
        "provider_id": "gemini",
        "display_name": "Gemini 2.5 Pro",
        "description": "High-capability multimodal reasoning, deep research, and long-context analysis.",
        "context_window": 2000000,
        "supports_vision": True,
        "supports_audio": True,
        "supports_video": True,
        "supports_streaming": True,
        "supports_tools": True,
        "is_default": False,
    },
    {
        "id": "gpt-4o-mini",
        "provider_id": "openai",
        "display_name": "GPT-4o Mini",
        "description": "Efficient low-latency model for daily tasks, writing, and quick code help.",
        "context_window": 128000,
        "supports_vision": True,
        "supports_audio": False,
        "supports_video": False,
        "supports_streaming": True,
        "supports_tools": True,
        "is_default": False,
    },
    {
        "id": "gpt-4o",
        "provider_id": "openai",
        "display_name": "GPT-4o",
        "description": "Versatile flagship model for reasoning, vision, coding, and structured outputs.",
        "context_window": 128000,
        "supports_vision": True,
        "supports_audio": True,
        "supports_video": False,
        "supports_streaming": True,
        "supports_tools": True,
        "is_default": False,
    },
    {
        "id": "claude-sonnet-4-20250514",
        "provider_id": "anthropic",
        "display_name": "Claude Sonnet 4",
        "description": "Balanced precision model favored for software engineering, artifacts, and writing.",
        "context_window": 200000,
        "supports_vision": True,
        "supports_audio": False,
        "supports_video": False,
        "supports_streaming": True,
        "supports_tools": True,
        "is_default": False,
    },
    {
        "id": "claude-3-5-haiku-latest",
        "provider_id": "anthropic",
        "display_name": "Claude 3.5 Haiku",
        "description": "Fast, crisp model for summarization, editing, and rapid drafting.",
        "context_window": 200000,
        "supports_vision": True,
        "supports_audio": False,
        "supports_video": False,
        "supports_streaming": True,
        "supports_tools": True,
        "is_default": False,
    },
    {
        "id": "local-llama3.2",
        "provider_id": "ollama",
        "display_name": "Llama 3.2 (Local Ollama)",
        "description": "Run completely privately via your configured OLLAMA_BASE_URL endpoint.",
        "context_window": 32768,
        "supports_vision": False,
        "supports_audio": False,
        "supports_video": False,
        "supports_streaming": True,
        "supports_tools": False,
        "is_default": False,
    },
]

DEFAULT_AGENTS = [
    {
        "id": "research-agent",
        "name": "Research Agent",
        "category": "Research",
        "description": "Breaks down complex topics, compares sources, and builds cited synthesis briefs.",
        "system_prompt": "You are the AI SUPER Research Agent. Produce structured, citation-aware briefs with clear assumptions.",
        "allowed_tools": ["web_search", "source_compare", "document_read"],
        "max_steps": 8,
        "requires_confirmation": False,
    },
    {
        "id": "coding-agent",
        "name": "Coding Agent",
        "category": "Engineering",
        "description": "Plans architecture, generates clean modular code, reviews diffs, and proposes tests.",
        "system_prompt": "You are the AI SUPER Coding Agent. Write clean, secure, idiomatic code with clear explanations.",
        "allowed_tools": ["read_workspace", "code_diff", "static_review"],
        "max_steps": 10,
        "requires_confirmation": True,
    },
    {
        "id": "writing-agent",
        "name": "Writing Agent",
        "category": "Creative",
        "description": "Drafts, polishes, summarizes, and adapts editorial, marketing, and technical copy.",
        "system_prompt": "You are the AI SUPER Writing Agent. Deliver crisp, audience-calibrated prose with strong structure.",
        "allowed_tools": ["style_guide", "document_read"],
        "max_steps": 5,
        "requires_confirmation": False,
    },
    {
        "id": "data-agent",
        "name": "Data Analysis Agent",
        "category": "Analytics",
        "description": "Inspects CSV/XLSX schemas, identifies trends, outliers, and generates SQL/Python snippets.",
        "system_prompt": "You are the AI SUPER Data Analysis Agent. Focus on rigorous statistical summaries and transparent caveats.",
        "allowed_tools": ["csv_parser", "stats_summary", "chart_spec"],
        "max_steps": 6,
        "requires_confirmation": False,
    },
    {
        "id": "document-agent",
        "name": "Document Agent",
        "category": "Productivity",
        "description": "Extracts clauses, comparisons, action items, and executive summaries across files.",
        "system_prompt": "You are the AI SUPER Document Agent. Cite exact sections and never fabricate missing details.",
        "allowed_tools": ["document_read", "multi_file_compare"],
        "max_steps": 6,
        "requires_confirmation": False,
    },
    {
        "id": "image-agent",
        "name": "Image Studio Agent",
        "category": "Media",
        "description": "Refines visual prompts, plans aspect ratios, variations, and art direction.",
        "system_prompt": "You are the AI SUPER Image Studio Agent. Craft vivid, precise generation prompts and layout guidance.",
        "allowed_tools": ["prompt_refine", "image_generate"],
        "max_steps": 4,
        "requires_confirmation": False,
    },
    {
        "id": "video-agent",
        "name": "Video Workspace Agent",
        "category": "Media",
        "description": "Produces scene breakdowns, timestamped summaries, SRT subtitles, and editing plans.",
        "system_prompt": "You are the AI SUPER Video Agent. Structure insights clearly by timestamp and scene.",
        "allowed_tools": ["transcript_read", "srt_export", "scene_breakdown"],
        "max_steps": 6,
        "requires_confirmation": False,
    },
    {
        "id": "productivity-agent",
        "name": "Productivity Agent",
        "category": "Operations",
        "description": "Converts messy notes into prioritized plans, checklists, schedules, and emails.",
        "system_prompt": "You are the AI SUPER Productivity Agent. Always require confirmation before any external send/action.",
        "allowed_tools": ["task_planner", "checklist_export"],
        "max_steps": 5,
        "requires_confirmation": True,
    },
]


def is_provider_configured(provider_id: str) -> bool:
    if provider_id == "openai":
        return bool(settings.openai_api_key)
    if provider_id == "gemini":
        return bool(settings.gemini_api_key)
    if provider_id == "anthropic":
        return bool(settings.anthropic_api_key)
    if provider_id == "ollama":
        return bool(settings.ollama_base_url)
    return False


def seed_database(db: Session) -> None:
    for p in DEFAULT_PROVIDERS:
        existing = db.get(AIProvider, p["id"])
        if not existing:
            db.add(AIProvider(**p))
    db.flush()

    for m in DEFAULT_MODELS:
        existing = db.get(AIModel, m["id"])
        if not existing:
            db.add(AIModel(**m))

    for a in DEFAULT_AGENTS:
        existing = db.get(AgentDefinition, a["id"])
        if not existing:
            db.add(
                AgentDefinition(
                    id=a["id"],
                    name=a["name"],
                    category=a["category"],
                    description=a["description"],
                    system_prompt=a["system_prompt"],
                    allowed_tools_json=json.dumps(a["allowed_tools"]),
                    max_steps=a["max_steps"],
                    requires_confirmation=a["requires_confirmation"],
                    is_enabled=True,
                )
            )
    db.commit()
