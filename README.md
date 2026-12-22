# AI SUPER — Complete All-in-One AI Ecosystem (No Sign-In Edition)

**Tagline:** `ONE APP. EVERY AI. UNLIMITED POSSIBILITIES.`

AI SUPER is an original cross-platform AI application (**Android APK + Web + FastAPI Backend + PostgreSQL Schema**) inspired by the publicly observable workflows of ChatGPT, Google Gemini, Claude, and Google Antigravity — engineered to work **directly from Splash to Dashboard with zero sign-in, login, signup, or mandatory account**.

## Repository Structure
- `app/` — Flutter 3.50 Android & Web application (all 20 screens, dark & light themes, local-first anonymous persistence, real SSE streaming client, original brand icon)
- `backend/` — Python FastAPI modular monolith (`/api/v1`), centralized AI model router (OpenAI, Gemini, Anthropic, Ollama), streaming chunked uploads up to **2 GB**, 8 permission-gated agents, isolated `X-Admin-Key` console, PostgreSQL DDL (`backend/db/schema.sql`), Dockerfile, and `pytest` suite
- `docs/` — Phase 1–13 research report, PRD & feature matrix, UI/UX design system, system architecture, database & API spec, security & testing report, deployment guide
- `docker-compose.yml` — PostgreSQL 16 + Redis 7 + FastAPI backend
- `.env.example` — Environment template (no secrets committed)

## Quick Start
1. **Backend:** `docker compose up --build -d` (after filling `.env` with any AI provider keys you want).
2. **Android APK:** `cd app && flutter build apk --release`
3. **Web App:** `cd app && flutter build web --release`
4. **Tests:** `cd backend && PYTHONPATH=. .venv/bin/pytest -v` and `cd app && flutter test`.
