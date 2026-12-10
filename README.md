# BookHive Flutter MVP & Sprint 1 Backend

Modular Flutter application built with `flutter_bloc`, `go_router`, `get_it`, `sqflite` offline-first local database, `AppLocalizations` (EN / FR / AR RTL), `firebase_messaging` + `flutter_local_notifications`, and a Python/SQLite REST API backend.

## Project Structure
- `lib/core/` — `config/`, `constants/`, `theme/`, `database/`, `widgets/`, `services/`, `router/`, `localization/`, `models/`, `bloc/`
- `lib/features/<feature>/` — `data/` (repositories), `logic/` (BLoCs/Cubits), `presentation/` (`screens/`, `widgets/`)
- `lib/l10n/` — `app_en.arb`, `app_fr.arb`, `app_ar.arb` and generated `app_localizations*.dart`
- `backend/` — Sprint 1 Python REST API + SQLite database (`server.py`, `db.py`, `test_api.py`)

## Quick Start
1. Start the Sprint 1 backend server (optional — the app runs offline-first too):
   ```powershell
   cd backend
   python server.py
   ```
2. Generate localizations & run the Flutter app:
   ```powershell
   flutter pub get
   flutter gen-l10n
   flutter run
   ```
3. Run tests:
   - Flutter: `flutter test`
   - Backend API: `cd backend; python -m unittest test_api.py -v`
