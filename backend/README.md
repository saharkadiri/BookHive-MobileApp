# BookHive Sprint 1 REST API Backend

Lightweight, zero-dependency Python REST API + SQLite persistence server aligned with `Releasing_Sprint_1.pdf`:
- **Backend (Partial)**: RESTful JSON endpoints backed by local SQLite (`bookhive_backend.db`). A new database starts empty.
- **Offline-First Sync**: `/api/sync` endpoint + per-entity CRUD endpoints
- **FCM (Minimal)**: `/api/fcm/register`, `/api/fcm/tokens`, and `/api/fcm/test-push`. Push requests require `FCM_SERVER_KEY` and a real registration token; delivery is never simulated.

This Python API is separate from Supabase. The Flutter app's current repositories use Supabase and local persistence; they do not call this API.

## Run the Backend
From the project root:
```sh
cd backend
python server.py
```
The API listens on `http://0.0.0.0:8000`.

## Run Backend Tests
```sh
cd backend
python -m unittest test_api.py -v
```
