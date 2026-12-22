# AI SUPER — Phase 5: Database Schema & REST API Specification

## 1. PostgreSQL Tables (15 Tables)
1. `anonymous_profiles` — `installation_id` (PK), `display_alias`, `created_at`, `last_seen_at`, `plan_tier`, `daily_requests`, `last_request_date`
2. `projects` — `id` (PK), `installation_id` (FK), `name`, `description`, `instructions`, `color_hex`, `created_at`, `updated_at`
3. `conversations` — `id` (PK), `installation_id` (FK), `project_id` (FK nullable), `title`, `model_id`, `is_pinned`, `created_at`, `updated_at`
4. `messages` — `id` (PK), `conversation_id` (FK), `role`, `content`, `model_id`, `tokens_in`, `tokens_out`, `feedback`, `metadata_json`, `created_at`
5. `attachments` — `id` (PK), `installation_id` (FK), `filename`, `safe_name`, `mime_type`, `size_bytes`, `sha256`, `storage_path`, `category`, `status`, `created_at`
6. `project_files` — `id` (PK), `project_id` (FK), `attachment_id` (FK), `created_at`
7. `ai_providers` — `id` (PK), `name`, `base_url`, `is_enabled`, `requires_key`, `env_key_name`, `updated_at`
8. `ai_models` — `id` (PK), `provider_id` (FK), `display_name`, `description`, `context_window`, `supports_vision`, `supports_audio`, `supports_video`, `supports_streaming`, `supports_tools`, `is_default`, `is_enabled`
9. `model_settings` — `id` (PK), `installation_id` (FK), `default_model_id`, `fallback_model_id`, `temperature`, `max_tokens`, `stream_enabled`, `updated_at`
10. `user_preferences` — `installation_id` (PK, FK), `theme_mode`, `accent_color`, `language`, `voice_name`, `custom_instructions`, `memory_enabled`, `compact_mode`, `updated_at`
11. `usage_records` — `id` (PK), `installation_id` (FK), `provider_id`, `model_id`, `endpoint`, `tokens_in`, `tokens_out`, `latency_ms`, `status_code`, `created_at`
12. `agent_definitions` — `id` (PK), `name`, `category`, `description`, `system_prompt`, `allowed_tools_json`, `max_steps`, `requires_confirmation`, `is_enabled`
13. `agent_runs` — `id` (PK), `installation_id` (FK), `agent_id` (FK), `task`, `status`, `steps_json`, `output`, `approved_sensitive`, `created_at`, `completed_at`
14. `notifications` — `id` (PK), `installation_id` (FK nullable), `title`, `body`, `level`, `is_read`, `created_at`
15. `audit_logs` — `id` (PK), `actor_type`, `actor_id`, `action`, `resource_type`, `resource_id`, `details_json`, `ip_hash`, `created_at`

Indexes: `(installation_id, updated_at)` on `conversations` & `projects`, `(conversation_id, created_at)` on `messages`, `(installation_id, created_at)` on `usage_records` & `agent_runs`, `(action, created_at)` on `audit_logs`.

## 2. Versioned REST API (`/api/v1`)
> **No authentication endpoints exist.** No `/login`, `/signup`, `/register`, `/otp`, `/oauth`, or `/token`.

### System & Preferences
- `GET /api/v1/health` — Public health, DB connectivity, version, provider availability count
- `GET /api/v1/preferences` — Get anonymous installation preferences
- `PUT /api/v1/preferences` — Update theme, language, voice, instructions, memory
- `DELETE /api/v1/data` — Erase all server-side data scoped to the caller's `X-Installation-Id`

### Conversations & Messages
- `POST /api/v1/chats`
- `GET /api/v1/chats?project_id=&q=&pinned=&limit=&offset=`
- `GET /api/v1/chats/{chat_id}`
- `PATCH /api/v1/chats/{chat_id}`
- `DELETE /api/v1/chats/{chat_id}`
- `POST /api/v1/chats/{chat_id}/messages`
- `GET /api/v1/chats/{chat_id}/messages`
- `POST /api/v1/messages/{message_id}/feedback`

### Models & Providers
- `GET /api/v1/providers`
- `GET /api/v1/providers/{provider_id}/models`
- `GET /api/v1/models`

### Projects
- `POST /api/v1/projects`
- `GET /api/v1/projects`
- `GET /api/v1/projects/{project_id}`
- `PATCH /api/v1/projects/{project_id}`
- `DELETE /api/v1/projects/{project_id}`
- `GET /api/v1/projects/{project_id}/export`

### Files & Large Resumable Video Uploads (up to 2 GB)
- `POST /api/v1/files/upload` — Single-file streaming upload
- `POST /api/v1/files/upload/init` — Initialize chunked upload session
- `PUT /api/v1/files/upload/{upload_id}/chunk?index=0` — Stream one chunk directly to disk
- `POST /api/v1/files/upload/{upload_id}/complete` — Verify chunks & finalize SHA-256
- `GET /api/v1/files`
- `GET /api/v1/files/{file_id}`
- `DELETE /api/v1/files/{file_id}`

### AI Gateway & Studios
- `POST /api/v1/ai/generate` — Unified completion via Model Router
- `POST /api/v1/ai/stream` — Server-Sent Events streaming completion
- `POST /api/v1/ai/image/generate` — Image generation adapter
- `POST /api/v1/ai/research` — Multi-step cited research endpoint
- `GET /api/v1/ai/agents` — List 8 specialized agents
- `POST /api/v1/ai/agents/execute` — Permission-gated agent execution + audit log
- `GET /api/v1/ai/agents/runs` — Anonymous agent execution history

### Voice
- `POST /api/v1/voice/sessions`
- `GET /api/v1/voice/sessions/{session_id}`
- `DELETE /api/v1/voice/sessions/{session_id}`

### Admin (Independently Protected via `X-Admin-Key`)
- `GET /api/v1/admin/health`
- `GET /api/v1/admin/analytics`
- `GET /api/v1/admin/audit-logs`
- `PATCH /api/v1/admin/providers/{provider_id}`
- `PATCH /api/v1/admin/models/{model_id}`
- `PUT /api/v1/admin/rate-limit`
