-- AI SUPER PostgreSQL Production Schema (No Sign-In Edition)
-- Compatible with PostgreSQL 15+

CREATE TABLE IF NOT EXISTS anonymous_profiles (
    installation_id VARCHAR(64) PRIMARY KEY,
    display_alias VARCHAR(80) NOT NULL DEFAULT 'Guest Explorer',
    plan_tier VARCHAR(24) NOT NULL DEFAULT 'free',
    daily_requests INTEGER NOT NULL DEFAULT 0,
    last_request_date VARCHAR(16) NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    last_seen_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS projects (
    id VARCHAR(36) PRIMARY KEY,
    installation_id VARCHAR(64) NOT NULL REFERENCES anonymous_profiles(installation_id) ON DELETE CASCADE,
    name VARCHAR(160) NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    instructions TEXT NOT NULL DEFAULT '',
    color_hex VARCHAR(16) NOT NULL DEFAULT '#3B82F6',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS ix_projects_install ON projects(installation_id, updated_at DESC);

CREATE TABLE IF NOT EXISTS conversations (
    id VARCHAR(36) PRIMARY KEY,
    installation_id VARCHAR(64) NOT NULL REFERENCES anonymous_profiles(installation_id) ON DELETE CASCADE,
    project_id VARCHAR(36) REFERENCES projects(id) ON DELETE SET NULL,
    title VARCHAR(240) NOT NULL DEFAULT 'New Conversation',
    model_id VARCHAR(120) NOT NULL DEFAULT 'gemini-2.5-flash',
    is_pinned BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS ix_conversations_install_updated ON conversations(installation_id, updated_at DESC);

CREATE TABLE IF NOT EXISTS messages (
    id VARCHAR(36) PRIMARY KEY,
    conversation_id VARCHAR(36) NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    role VARCHAR(24) NOT NULL CHECK (role IN ('user', 'assistant', 'system')),
    content TEXT NOT NULL,
    model_id VARCHAR(120) NOT NULL DEFAULT '',
    tokens_in INTEGER NOT NULL DEFAULT 0,
    tokens_out INTEGER NOT NULL DEFAULT 0,
    feedback VARCHAR(16) CHECK (feedback IN ('up', 'down') OR feedback IS NULL),
    metadata_json TEXT NOT NULL DEFAULT '{}',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS ix_messages_conv_created ON messages(conversation_id, created_at ASC);

CREATE TABLE IF NOT EXISTS attachments (
    id VARCHAR(36) PRIMARY KEY,
    installation_id VARCHAR(64) NOT NULL REFERENCES anonymous_profiles(installation_id) ON DELETE CASCADE,
    filename VARCHAR(255) NOT NULL,
    safe_name VARCHAR(255) NOT NULL,
    mime_type VARCHAR(120) NOT NULL DEFAULT 'application/octet-stream',
    size_bytes BIGINT NOT NULL DEFAULT 0,
    sha256 VARCHAR(64) NOT NULL DEFAULT '',
    storage_path TEXT NOT NULL,
    category VARCHAR(32) NOT NULL DEFAULT 'document',
    status VARCHAR(24) NOT NULL DEFAULT 'ready',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS project_files (
    id VARCHAR(36) PRIMARY KEY,
    project_id VARCHAR(36) NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    attachment_id VARCHAR(36) NOT NULL REFERENCES attachments(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS ai_providers (
    id VARCHAR(48) PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    base_url VARCHAR(255) NOT NULL DEFAULT '',
    is_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    requires_key BOOLEAN NOT NULL DEFAULT TRUE,
    env_key_name VARCHAR(80) NOT NULL DEFAULT '',
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS ai_models (
    id VARCHAR(120) PRIMARY KEY,
    provider_id VARCHAR(48) NOT NULL REFERENCES ai_providers(id) ON DELETE CASCADE,
    display_name VARCHAR(160) NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    context_window INTEGER NOT NULL DEFAULT 128000,
    supports_vision BOOLEAN NOT NULL DEFAULT FALSE,
    supports_audio BOOLEAN NOT NULL DEFAULT FALSE,
    supports_video BOOLEAN NOT NULL DEFAULT FALSE,
    supports_streaming BOOLEAN NOT NULL DEFAULT TRUE,
    supports_tools BOOLEAN NOT NULL DEFAULT FALSE,
    is_default BOOLEAN NOT NULL DEFAULT FALSE,
    is_enabled BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS model_settings (
    id VARCHAR(36) PRIMARY KEY,
    installation_id VARCHAR(64) UNIQUE NOT NULL REFERENCES anonymous_profiles(installation_id) ON DELETE CASCADE,
    default_model_id VARCHAR(120) NOT NULL DEFAULT 'gemini-2.5-flash',
    fallback_model_id VARCHAR(120) NOT NULL DEFAULT 'gpt-4o-mini',
    temperature REAL NOT NULL DEFAULT 0.7,
    max_tokens INTEGER NOT NULL DEFAULT 2048,
    stream_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS user_preferences (
    installation_id VARCHAR(64) PRIMARY KEY REFERENCES anonymous_profiles(installation_id) ON DELETE CASCADE,
    theme_mode VARCHAR(16) NOT NULL DEFAULT 'dark',
    accent_color VARCHAR(16) NOT NULL DEFAULT '#3B82F6',
    language VARCHAR(16) NOT NULL DEFAULT 'en',
    voice_name VARCHAR(48) NOT NULL DEFAULT 'Nova',
    custom_instructions TEXT NOT NULL DEFAULT '',
    memory_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    compact_mode BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS usage_records (
    id VARCHAR(36) PRIMARY KEY,
    installation_id VARCHAR(64) NOT NULL,
    provider_id VARCHAR(48) NOT NULL DEFAULT '',
    model_id VARCHAR(120) NOT NULL DEFAULT '',
    endpoint VARCHAR(120) NOT NULL DEFAULT '',
    tokens_in INTEGER NOT NULL DEFAULT 0,
    tokens_out INTEGER NOT NULL DEFAULT 0,
    latency_ms INTEGER NOT NULL DEFAULT 0,
    status_code INTEGER NOT NULL DEFAULT 200,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS ix_usage_install_created ON usage_records(installation_id, created_at DESC);

CREATE TABLE IF NOT EXISTS agent_definitions (
    id VARCHAR(48) PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    category VARCHAR(48) NOT NULL,
    description TEXT NOT NULL,
    system_prompt TEXT NOT NULL,
    allowed_tools_json TEXT NOT NULL DEFAULT '[]',
    max_steps INTEGER NOT NULL DEFAULT 6,
    requires_confirmation BOOLEAN NOT NULL DEFAULT FALSE,
    is_enabled BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS agent_runs (
    id VARCHAR(36) PRIMARY KEY,
    installation_id VARCHAR(64) NOT NULL,
    agent_id VARCHAR(48) NOT NULL REFERENCES agent_definitions(id) ON DELETE CASCADE,
    task TEXT NOT NULL,
    status VARCHAR(32) NOT NULL DEFAULT 'completed',
    steps_json TEXT NOT NULL DEFAULT '[]',
    output TEXT NOT NULL DEFAULT '',
    approved_sensitive BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS notifications (
    id VARCHAR(36) PRIMARY KEY,
    installation_id VARCHAR(64),
    title VARCHAR(160) NOT NULL,
    body TEXT NOT NULL,
    level VARCHAR(24) NOT NULL DEFAULT 'info',
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS audit_logs (
    id VARCHAR(36) PRIMARY KEY,
    actor_type VARCHAR(24) NOT NULL DEFAULT 'anonymous',
    actor_id VARCHAR(64) NOT NULL DEFAULT '',
    action VARCHAR(120) NOT NULL,
    resource_type VARCHAR(64) NOT NULL DEFAULT '',
    resource_id VARCHAR(64) NOT NULL DEFAULT '',
    details_json TEXT NOT NULL DEFAULT '{}',
    ip_hash VARCHAR(32) NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS ix_audit_action_created ON audit_logs(action, created_at DESC);
