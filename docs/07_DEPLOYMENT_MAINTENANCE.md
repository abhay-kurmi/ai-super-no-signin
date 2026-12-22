# AI SUPER — Deployment & Maintenance Guide

## 1. Run Backend with Docker Compose (Recommended)
```bash
cd /home/antigravity/ai_super
cp .env.example .env
# Edit .env and add any combination of GEMINI_API_KEY, OPENAI_API_KEY,
# ANTHROPIC_API_KEY, OLLAMA_BASE_URL, and ADMIN_API_KEY
docker compose up --build -d
```
- Swagger / OpenAPI docs: `http://localhost:8000/docs`
- Health check: `http://localhost:8000/api/v1/health`

## 2. Run Backend Locally (SQLite Dev Fallback)
```bash
cd /home/antigravity/ai_super/backend
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
ADMIN_API_KEY="change-me" .venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8000
```

## 3. Connect the Android APK or Web App
1. Open **AI SUPER** (Splash → Dashboard, no sign-in required).
2. Open the navigation drawer → **Help & Backend Setup**.
3. Enter your backend URL (Android emulator: `http://10.0.2.2:8000`; real phone/production: `https://api.yourdomain.com`).
4. Tap **Save & Test Connection**.
5. Open **Models & Providers** to see live `Ready` status for every configured provider.

## 4. Rebuild Release Android APK
```bash
cd /home/antigravity/ai_super/app
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
Output APK: `app/build/app/outputs/flutter-apk/app-release.apk`

## 5. Build Flutter Web Bundle
```bash
cd /home/antigravity/ai_super/app
flutter build web --release
```
Output: `app/build/web/`

## 6. Maintenance Checklist
- **Database backups:** Schedule daily `pg_dump` snapshots of PostgreSQL `ai_super`.
- **Upload cleanup:** Run periodic retention sweep for abandoned chunk directories older than 24 hours.
- **Rate limit tuning:** Adjust `RATE_LIMIT_RPM` / `AI_RATE_LIMIT_RPM` live via `PUT /api/v1/admin/rate-limit` using `X-Admin-Key`.
- **Dependency updates:** Audit `requirements.txt` (`pip-audit`) and `pubspec.yaml` (`flutter pub outdated`) monthly.
