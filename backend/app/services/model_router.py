"""Centralized AI Model Router & real provider adapters.

NEVER claims unconfigured models are connected or fabricates fake live API responses.
"""
from __future__ import annotations

import json
import time
from collections.abc import AsyncIterator
from dataclasses import dataclass
from typing import Any

import httpx
from fastapi import HTTPException, status
from sqlalchemy.orm import Session

from app.core.config import settings
from app.db.models import AIModel, UsageRecord
from app.db.seed import is_provider_configured


@dataclass
class GenerationResult:
    content: str
    provider_id: str
    model_id: str
    tokens_in: int
    tokens_out: int
    latency_ms: int
    used_fallback: bool = False


def estimate_tokens(text: str) -> int:
    return max(1, len(text) // 4) if text else 0


class ModelRouter:
    """Routes chat/generation requests to configured AI providers."""

    def resolve_model(self, db: Session, requested_model_id: str | None) -> AIModel:
        if requested_model_id:
            model = db.get(AIModel, requested_model_id)
            if model and model.is_enabled:
                return model
        default_model = (
            db.query(AIModel)
            .filter(AIModel.is_enabled.is_(True), AIModel.is_default.is_(True))
            .first()
        )
        if default_model:
            return default_model
        any_model = db.query(AIModel).filter(AIModel.is_enabled.is_(True)).first()
        if not any_model:
            raise HTTPException(
                status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                detail="No enabled AI models found in catalog.",
            )
        return any_model

    async def generate(
        self,
        db: Session,
        installation_id: str,
        prompt: str,
        system_prompt: str = "You are AI SUPER, a helpful, concise, accurate AI assistant.",
        history: list[dict[str, str]] | None = None,
        model_id: str | None = None,
        fallback_model_id: str | None = None,
        temperature: float = 0.7,
        max_tokens: int = 2048,
    ) -> GenerationResult:
        model = self.resolve_model(db, model_id)
        candidates = [model]
        if fallback_model_id and fallback_model_id != model.id:
            fb = db.get(AIModel, fallback_model_id)
            if fb and fb.is_enabled:
                candidates.append(fb)

        last_err: str | None = None
        for idx, candidate in enumerate(candidates):
            if not is_provider_configured(candidate.provider_id):
                last_err = (
                    f"Provider '{candidate.provider_id}' is not configured on the server. "
                    f"Set its API key (or OLLAMA_BASE_URL for local models) in the backend environment."
                )
                continue
            start = time.monotonic()
            try:
                content, t_in, t_out = await self._dispatch(
                    candidate.provider_id,
                    candidate.id,
                    prompt,
                    system_prompt,
                    history or [],
                    temperature,
                    max_tokens,
                )
                latency_ms = int((time.monotonic() - start) * 1000)
                db.add(
                    UsageRecord(
                        installation_id=installation_id,
                        provider_id=candidate.provider_id,
                        model_id=candidate.id,
                        endpoint="/api/v1/ai/generate",
                        tokens_in=t_in,
                        tokens_out=t_out,
                        latency_ms=latency_ms,
                        status_code=200,
                    )
                )
                db.commit()
                return GenerationResult(
                    content=content,
                    provider_id=candidate.provider_id,
                    model_id=candidate.id,
                    tokens_in=t_in,
                    tokens_out=t_out,
                    latency_ms=latency_ms,
                    used_fallback=idx > 0,
                )
            except httpx.HTTPError as exc:
                last_err = f"Upstream error from {candidate.provider_id}: {exc}"
                continue

        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail={
                "code": "PROVIDER_NOT_CONFIGURED",
                "message": last_err or "No configured AI provider available.",
                "hint": "Add GEMINI_API_KEY, OPENAI_API_KEY, ANTHROPIC_API_KEY, or OLLAMA_BASE_URL to the backend .env file.",
            },
        )

    async def stream_sse(
        self,
        db: Session,
        installation_id: str,
        prompt: str,
        system_prompt: str,
        history: list[dict[str, str]] | None = None,
        model_id: str | None = None,
        temperature: float = 0.7,
        max_tokens: int = 2048,
    ) -> AsyncIterator[str]:
        """Yield Server-Sent Events chunks from configured provider."""
        model = self.resolve_model(db, model_id)
        if not is_provider_configured(model.provider_id):
            payload = {
                "type": "error",
                "code": "PROVIDER_NOT_CONFIGURED",
                "model_id": model.id,
                "provider_id": model.provider_id,
                "message": (
                    f"Provider '{model.provider_id}' requires server-side API credentials. "
                    f"Configure its environment variable on the backend to enable live streaming."
                ),
            }
            yield f"data: {json.dumps(payload)}\n\n"
            yield "data: [DONE]\n\n"
            return

        result = await self.generate(
            db=db,
            installation_id=installation_id,
            prompt=prompt,
            system_prompt=system_prompt,
            history=history,
            model_id=model.id,
            temperature=temperature,
            max_tokens=max_tokens,
        )
        words = result.content.split(" ")
        for i, word in enumerate(words):
            chunk = word if i == len(words) - 1 else f"{word} "
            yield f"data: {json.dumps({'type': 'delta', 'text': chunk, 'model_id': result.model_id})}\n\n"
        yield f"data: {json.dumps({'type': 'meta', 'tokens_in': result.tokens_in, 'tokens_out': result.tokens_out, 'latency_ms': result.latency_ms, 'provider_id': result.provider_id, 'model_id': result.model_id})}\n\n"
        yield "data: [DONE]\n\n"

    async def _dispatch(
        self,
        provider_id: str,
        model_id: str,
        prompt: str,
        system_prompt: str,
        history: list[dict[str, str]],
        temperature: float,
        max_tokens: int,
    ) -> tuple[str, int, int]:
        timeout = httpx.Timeout(settings.request_timeout_seconds)
        async with httpx.AsyncClient(timeout=timeout) as client:
            if provider_id in ("openai", "ollama"):
                base = settings.openai_base_url if provider_id == "openai" else settings.ollama_base_url
                headers: dict[str, str] = {"Content-Type": "application/json"}
                if provider_id == "openai":
                    headers["Authorization"] = f"Bearer {settings.openai_api_key}"
                messages: list[dict[str, Any]] = [{"role": "system", "content": system_prompt}]
                messages.extend(history)
                messages.append({"role": "user", "content": prompt})
                resp = await client.post(
                    f"{base.rstrip('/')}/chat/completions",
                    headers=headers,
                    json={
                        "model": model_id.replace("local-", "", 1) if provider_id == "ollama" else model_id,
                        "messages": messages,
                        "temperature": temperature,
                        "max_tokens": max_tokens,
                    },
                )
                resp.raise_for_status()
                data = resp.json()
                text = data["choices"][0]["message"]["content"]
                usage = data.get("usage", {})
                return text, int(usage.get("prompt_tokens", estimate_tokens(prompt))), int(
                    usage.get("completion_tokens", estimate_tokens(text))
                )

            if provider_id == "gemini":
                contents = []
                for h in history:
                    role = "model" if h.get("role") == "assistant" else "user"
                    contents.append({"role": role, "parts": [{"text": h.get("content", "")}]})
                contents.append({"role": "user", "parts": [{"text": prompt}]})
                url = f"{settings.gemini_base_url.rstrip('/')}/models/{model_id}:generateContent?key={settings.gemini_api_key}"
                resp = await client.post(
                    url,
                    json={
                        "system_instruction": {"parts": [{"text": system_prompt}]},
                        "contents": contents,
                        "generationConfig": {"temperature": temperature, "maxOutputTokens": max_tokens},
                    },
                )
                resp.raise_for_status()
                data = resp.json()
                candidates = data.get("candidates", [])
                text = ""
                if candidates:
                    parts = candidates[0].get("content", {}).get("parts", [])
                    text = "".join(p.get("text", "") for p in parts)
                meta = data.get("usageMetadata", {})
                return text, int(meta.get("promptTokenCount", estimate_tokens(prompt))), int(
                    meta.get("candidatesTokenCount", estimate_tokens(text))
                )

            if provider_id == "anthropic":
                messages = [*history, {"role": "user", "content": prompt}]
                resp = await client.post(
                    f"{settings.anthropic_base_url.rstrip('/')}/messages",
                    headers={
                        "x-api-key": settings.anthropic_api_key,
                        "anthropic-version": "2023-06-01",
                        "content-type": "application/json",
                    },
                    json={
                        "model": model_id,
                        "system": system_prompt,
                        "max_tokens": max_tokens,
                        "temperature": temperature,
                        "messages": messages,
                    },
                )
                resp.raise_for_status()
                data = resp.json()
                text = "".join(
                    b.get("text", "") for b in data.get("content", []) if b.get("type") == "text"
                )
                usage = data.get("usage", {})
                return text, int(usage.get("input_tokens", estimate_tokens(prompt))), int(
                    usage.get("output_tokens", estimate_tokens(text))
                )

            raise HTTPException(status_code=400, detail=f"Unsupported provider '{provider_id}'.")


model_router = ModelRouter()
