# AI SUPER — Phase 4: System Architecture

## 1. Architectural Style
Modular monolith backend (**Python FastAPI**) + unified cross-platform frontend (**Flutter 3.50** for Android APK and Web) + **PostgreSQL** (with SQLite dev fallback) + **Redis** (optional distributed rate-limit/cache) + **S3-compatible Object Storage** (with local streaming disk backend).

```mermaid
flowchart TD
    Client["AI SUPER Frontend (Android APK / Flutter Web)"]
    Client -->|"HTTPS / SSE / X-Installation-Id (No Sign-In)"| Gateway["FastAPI API Gateway (/api/v1)"]
    Gateway --> Sec["Security Middleware (Rate Limit, Validation, Headers, CORS)"]
    Sec --> Router["AI Model Router & Provider Gateway"]
    Sec --> Core["Modular Services"]
    Core --> Conv["Conversations & Messages"]
    Core --> Proj["Projects & Files (Chunked 2 GB)"]
    Core --> Voice["Voice Session Broker"]
    Core --> Media["Image & Video Workspace"]
    Core --> Research["Deep Research Service"]
    Core --> Agents["Agent Orchestration (Permissions & Logs)"]
    Core --> Admin["Admin Service (Isolated X-Admin-Key)"]
    Router --> OpenAI["OpenAI API"]
    Router --> Gemini["Google Gemini API"]
    Router --> Claude["Anthropic Claude API"]
    Router --> Local["Ollama / OpenAI-Compatible"]
    Core --> DB[("PostgreSQL / SQLite")]
    Core --> Cache[("Redis / Memory Rate Limiter")]
    Core --> Blob[("Object Storage / Local Stream Disk")]
```

## 2. Backend Module Layout (`/backend/app`)
1. `core/config.py` — Environment settings, provider key detection (never exposed to frontend).
2. `core/security.py` — Sliding-window rate limiter, installation-ID validator, admin key HMAC check, filename sanitization, MIME allowlist, prompt-injection delimiters.
3. `db/models.py` — SQLAlchemy ORM schema matching all 15 PostgreSQL tables.
4. `db/database.py` — Engine, session dependency, automatic table init.
5. `services/model_router.py` — Centralized provider registry, honest availability flags, fallback routing, OpenAI/Gemini/Anthropic/Ollama HTTP adapters, SSE streaming.
6. `services/file_service.py` — Single-shot & multipart/resumable chunked uploads up to **2 GB** (streamed in chunks directly to disk).
7. `services/agent_service.py` — 8 built-in agent definitions, tool permission enforcement, step limits, sensitive-action approval flag, audit logging.
8. `services/research_service.py` — Multi-step cited research orchestrator.
9. `services/media_service.py` — Image generation & video metadata/transcription/SRT workflows.
10. `api/v1/router.py` — Complete versioned REST + SSE endpoints (zero login/registration routes).
11. `api/v1/admin.py` — Independently protected Admin endpoints (`/api/v1/admin/*`).

## 3. Zero-Auth Data Scoping
- No JWTs, no passwords, no OAuth logins, no `/auth/*` endpoints.
- Every installation generates a UUID v4 stored locally and sends `X-Installation-Id`.
- Server auto-creates/updates an `anonymous_profiles` record (zero PII collected).
- Administrative APIs are completely separated using a server-configured `ADMIN_API_KEY` header (`X-Admin-Key`) verified via `hmac.compare_digest`. If `ADMIN_API_KEY` is unset, admin endpoints fail closed (`503`).

## 4. Coding Workspace Security Model
- Never executes arbitrary user-submitted code on the API host.
- Code editor operates on client-side local workspace files + server-assisted AI explanation/review/generation.
- Terminal panel exposes a safe simulated/read-only preview and explicitly documents that live execution requires an isolated container sandbox (e.g., gVisor / Firecracker / Docker `--network=none`).
