# AI SUPER — Phase 2: Product Requirements Document & Feature Matrix

## 1. Product Vision
**AI SUPER** is an original, cross-platform (Android APK + Web), all-in-one AI workspace unifying chat, multi-model routing, voice conversation, image studio, video workspace, document analysis, deep research, coding workspace, projects, and permission-scoped AI agents — **with zero sign-in or account creation**.

**Tagline:** `ONE APP. EVERY AI. UNLIMITED POSSIBILITIES.`

## 2. Non-Negotiable No-Sign-In Contract
- App launch flow: **Splash Screen → Main Dashboard** (no redirects, no auth modals).
- Prohibited elements: login screen, signup, registration, email/phone/OTP verification, password reset, Google/Apple/social login, account creation prompts, sign-in buttons, auth-gated features.
- Identity model: cryptographically random `installation_id` (UUID v4) generated locally on first launch and stored in local storage. Sent as `X-Installation-Id` for scoped anonymous profiles and rate limiting.
- Encrypted backup option: local JSON export with optional user-supplied passphrase encryption (client-side), requiring no account.

## 3. Complete Screen Inventory (20 Screens)

| # | Screen | Route / Tab | Primary Capability | Sign-In Required? |
| --- | --- | --- | --- | --- |
| 1 | Splash Screen | `/` | Original AI SUPER logo, animated gradient reveal, tagline, auto-navigate to Dashboard | NO |
| 2 | Main Dashboard | `/dashboard` | Quick studio tiles, recent chats, active projects, active model pill, usage card | NO |
| 3 | AI Chat Screen | `/chat` | Streaming SSE chat, markdown/code/tables/math, edit/regen/stop/copy/share/feedback | NO |
| 4 | Model Selection | `/models` | Provider tabs, model capabilities, context length, availability status, router fallback | NO |
| 5 | Voice Conversation | `/voice` | Live audio orb/waveform, voice selector, mute/unmute, interrupt, VAD, transcript | NO |
| 6 | Image Generation | `/images` | Text-to-image, edit/variation prompt, resolution & aspect ratio selector, gallery/download | NO |
| 7 | Video Workspace | `/video` | Resumable chunked upload (up to 2 GB), summary, transcript, SRT, scenes, video Q&A | NO |
| 8 | File & Document Analysis | `/files` | PDF/DOCX/DOC/TXT/CSV/XLSX/PPTX/Image/Audio/Video/Code upload, multi-file Q&A & compare | NO |
| 9 | Research Workspace | `/research` | Web search / deep research mode, step tracker, citations, comparison, report export | NO |
| 10 | Coding Workspace | `/coding` | File explorer, syntax-highlighted editor, multi-language selector, isolated terminal, git view | NO |
| 11 | Agent Workspace | `/agents` | 8 specialized agents, tool permissions, step limits, sensitive-action confirm, run logs | NO |
| 12 | Projects & Workspaces | `/projects` | Create/rename/delete projects, instructions, files, scoped chats, search, JSON export | NO |
| 13 | Conversation History | `/history` | Pinned & chronological threads, search, rename, delete, share, filter by project | NO |
| 14 | Global Search | `/search` | Instant search across chats, messages, projects, files, research reports, images | NO |
| 15 | Appearance Settings | `/settings/appearance` | Dark/Light/System theme, accent preset, font scale, compact mode | NO |
| 16 | AI Settings | `/settings/ai` | Default model, fallback model, custom instructions, temperature, streaming, language | NO |
| 17 | Privacy Settings | `/settings/privacy` | Local memory toggle, anonymous ID view/rotate, history retention, diagnostic opt-out | NO |
| 18 | Local Data Management | `/settings/data` | Storage usage breakdown, export/import encrypted backup JSON, clear cache/all data | NO |
| 19 | Help & Support | `/help` | No-sign-in FAQ, provider key setup guide, backend URL configuration, diagnostics | NO |
| 20 | Admin Dashboard | `/admin` | Separately key-protected (`X-Admin-Key`): health, providers, models, rate limits, audit logs | Admin key only (isolated from public app) |

## 4. Feature Matrix by Module

| Module | Local / Offline Ready | Backend API Backing | External Provider Needed for Live AI |
| --- | --- | --- | --- |
| 1. AI Chat Assistant | Full local thread persistence | `POST /chats`, `POST /ai/stream`, `POST /messages/{id}/feedback` | Yes (OpenAI / Gemini / Anthropic / Ollama) |
| 2. Multiple AI Models | Cached catalog & selection | `GET /models`, `GET /providers` | Reported honestly per server env keys |
| 3. Live Voice Conversation | UI, mic controls, session state, transcript | `POST /voice/sessions`, WebSocket hook | Yes (Voice/STT/TTS provider) |
| 4. AI Image Generation | Local history & gallery UI | `POST /ai/image/generate` | Yes (Image provider key) |
| 5. AI Video Workspace | Upload queue, metadata, subtitle viewer | `POST /files/upload/init|chunk|complete` | Yes (Video/multimodal provider) |
| 6. Document & File Analysis | Local metadata & text preview | `POST /files/upload`, `GET /files/{id}` | Parsing works locally; Q&A uses AI provider |
| 7. AI Search & Research | History & report viewer | `POST /ai/research` | Yes (Search/AI provider) |
| 8. AI Coding Workspace | Local file explorer, editor, syntax highlight | `POST /ai/generate`, sandbox info | Generation uses AI provider |
| 9. Projects & Workspaces | Full CRUD + export locally | `GET/POST/PATCH/DELETE /projects` | None (works offline & synced) |
| 10. AI Agents | 8 agent definitions, perms, local logs | `POST /ai/agents/execute` | Execution uses AI provider |
| 11. Personalization | Full local persistence | `GET/PUT /preferences` | None |

## 5. Non-Functional Requirements
- **Performance:** Cold start < 2s to Splash, Dashboard rendered immediately after brief brand reveal (~1.1s). Chunked uploads stream directly to disk in 4 MB chunks — never buffering 2 GB files in RAM.
- **Security:** Zero secrets in Flutter/Web client bundles. Rate limiting per installation ID & IP. Strict MIME/extension allowlists. Admin endpoints protected by constant-time `X-Admin-Key` check.
- **Accessibility:** WCAG AA contrast targets in both Dark and Light themes, semantic labels, minimum 48dp touch targets on Android.
- **Observability:** Structured JSON logs, request IDs, health endpoint `/api/v1/health`, audit logs for sensitive & admin actions.
