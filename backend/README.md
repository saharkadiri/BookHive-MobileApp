# BookHive Sprint 1 REST API Backend

Lightweight, zero-dependency Python REST API + SQLite persistence server aligned with `Releasing_Sprint_1.pdf`:
- **Backend (Partial)**: RESTful JSON endpoints backed by SQLite (`bookhive_backend.db`)
- **Offline-First Sync**: `/api/sync` endpoint + per-entity CRUD endpoints
- **FCM (Minimal)**: `/api/fcm/register`, `/api/fcm/tokens`, and `/api/fcm/test-push` (dispatches real FCM if `FCM_SERVER_KEY` is set, and logs + creates a live notification for Sprint 1 demos)

## Run the Backend
From the `bookhive_mvp/` root:
```powershell
cd backend
python server.py
```
The API listens on `http://0.0.0.0:8000`.
- **Android Emulator** connects via `http://10.0.2.2:8000` (already the default in `AppConfig`).
- **Windows / Web / iOS Simulator** connects via `http://127.0.0.1:8000`.

## Run Backend Tests
```powershell
cd backend
python -m unittest test_api.py -v
```
