"""Comprehensive pytest suite for AI SUPER FastAPI backend (No Sign-In Edition)."""
from __future__ import annotations

import io
import os

os.environ["DATABASE_URL"] = "sqlite:///./test_ai_super.db"
os.environ["UPLOAD_DIR"] = "./test_uploads"
os.environ["ADMIN_API_KEY"] = "test-admin-secret-12345"

from fastapi.testclient import TestClient

from app.main import app

INSTALL_HEADERS = {"X-Installation-Id": "11111111-2222-3333-4444-555555555555"}
OTHER_HEADERS = {"X-Installation-Id": "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"}
ADMIN_HEADERS = {"X-Admin-Key": "test-admin-secret-12345"}


def test_no_auth_routes_exist():
    paths = list(app.openapi().get("paths", {}).keys())
    assert len(paths) >= 20
    for forbidden in ["/login", "/signup", "/register", "/otp", "/oauth", "/auth"]:
        assert not any(forbidden in p for p in paths), f"Forbidden auth route found: {forbidden}"


def test_health_no_sign_in():
    with TestClient(app) as client:
        r = client.get("/api/v1/health")
        assert r.status_code == 200
        body = r.json()
        assert body["status"] == "ok"
        assert body["auth_required"] is False
        assert body["mode"] == "no-sign-in"
        assert r.headers.get("X-Content-Type-Options") == "nosniff"


def test_models_and_providers_honest_status():
    with TestClient(app) as client:
        r = client.get("/api/v1/models", headers=INSTALL_HEADERS)
        assert r.status_code == 200
        models = r.json()["models"]
        assert len(models) >= 6
        assert all("available" in m and "status_label" in m for m in models)


def test_conversations_and_messages_crud_isolated_by_installation():
    with TestClient(app) as client:
        c = client.post(
            "/api/v1/chats",
            json={"title": "Architecture Chat", "model_id": "gemini-2.5-flash"},
            headers=INSTALL_HEADERS,
        )
        assert c.status_code == 201
        chat_id = c.json()["id"]

        # Another anonymous installation cannot read it
        r_other = client.get(f"/api/v1/chats/{chat_id}", headers=OTHER_HEADERS)
        assert r_other.status_code == 404

        m = client.post(
            f"/api/v1/chats/{chat_id}/messages",
            json={"role": "user", "content": "Hello AI SUPER!"},
            headers=INSTALL_HEADERS,
        )
        assert m.status_code == 201
        msg_id = m.json()["id"]

        fb = client.post(
            f"/api/v1/messages/{msg_id}/feedback",
            json={"feedback": "up"},
            headers=INSTALL_HEADERS,
        )
        assert fb.status_code == 200 and fb.json()["feedback"] == "up"

        p = client.patch(
            f"/api/v1/chats/{chat_id}",
            json={"is_pinned": True, "title": "Pinned Chat"},
            headers=INSTALL_HEADERS,
        )
        assert p.status_code == 200 and p.json()["is_pinned"] is True

        d = client.delete(f"/api/v1/chats/{chat_id}", headers=INSTALL_HEADERS)
        assert d.status_code == 200


def test_projects_and_export_without_sign_in():
    with TestClient(app) as client:
        p = client.post(
            "/api/v1/projects",
            json={"name": "Mobile Launch", "instructions": "Be concise."},
            headers=INSTALL_HEADERS,
        )
        assert p.status_code == 201
        pid = p.json()["id"]

        exp = client.get(f"/api/v1/projects/{pid}/export", headers=INSTALL_HEADERS)
        assert exp.status_code == 200
        assert exp.json()["project"]["name"] == "Mobile Launch"


def test_chunked_resumable_upload_and_extension_validation():
    with TestClient(app) as client:
        bad = client.post(
            "/api/v1/files/upload",
            files={"file": ("evil.exe", io.BytesIO(b"MZ"), "application/octet-stream")},
            headers=INSTALL_HEADERS,
        )
        assert bad.status_code == 400

        init = client.post(
            "/api/v1/files/upload/init",
            json={"filename": "demo.mp4", "total_size": 10, "total_chunks": 2, "mime_type": "video/mp4"},
            headers=INSTALL_HEADERS,
        )
        assert init.status_code == 200
        uid = init.json()["upload_id"]

        c0 = client.put(
            f"/api/v1/files/upload/{uid}/chunk?index=0",
            files={"chunk": ("part0", io.BytesIO(b"hello"), "application/octet-stream")},
            headers=INSTALL_HEADERS,
        )
        c1 = client.put(
            f"/api/v1/files/upload/{uid}/chunk?index=1",
            files={"chunk": ("part1", io.BytesIO(b"world"), "application/octet-stream")},
            headers=INSTALL_HEADERS,
        )
        assert c0.status_code == 200 and c1.status_code == 200

        done = client.post(f"/api/v1/files/upload/{uid}/complete", headers=INSTALL_HEADERS)
        assert done.status_code == 201
        assert done.json()["size_bytes"] == 10
        assert done.json()["category"] == "video"


def test_agents_confirmation_gate():
    with TestClient(app) as client:
        agents = client.get("/api/v1/ai/agents", headers=INSTALL_HEADERS)
        assert agents.status_code == 200
        assert len(agents.json()["agents"]) == 8

        # Coding agent requires explicit confirmation
        r = client.post(
            "/api/v1/ai/agents/execute",
            json={"agent_id": "coding-agent", "task": "Refactor auth module", "approved_sensitive": False},
            headers=INSTALL_HEADERS,
        )
        assert r.status_code == 200
        assert r.json()["status"] == "confirmation_required"


def test_admin_endpoints_isolated_and_protected():
    with TestClient(app) as client:
        assert client.get("/api/v1/admin/health").status_code == 403
        assert client.get("/api/v1/admin/health", headers={"X-Admin-Key": "wrong"}).status_code == 403
        ok = client.get("/api/v1/admin/analytics", headers=ADMIN_HEADERS)
        assert ok.status_code == 200
        assert "conversations" in ok.json()


def test_voice_session_lifecycle():
    with TestClient(app) as client:
        s = client.post("/api/v1/voice/sessions", json={"voice_name": "Nova"}, headers=INSTALL_HEADERS)
        assert s.status_code == 201
        sid = s.json()["session_id"]
        assert client.get(f"/api/v1/voice/sessions/{sid}", headers=INSTALL_HEADERS).status_code == 200
        assert client.delete(f"/api/v1/voice/sessions/{sid}", headers=INSTALL_HEADERS).status_code == 200


def test_invalid_installation_id_rejected():
    with TestClient(app) as client:
        r = client.get("/api/v1/chats", headers={"X-Installation-Id": "bad; DROP TABLE chats;"})
        assert r.status_code == 400
