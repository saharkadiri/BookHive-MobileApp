# BookHive Flutter MVP & Sprint 1 Backend

Modular Flutter application built with `flutter_bloc`, `go_router`, `get_it`, `sqflite` offline-first local database, `AppLocalizations` (EN / FR / AR RTL), `firebase_messaging` + `flutter_local_notifications`, and Supabase for authentication and cloud data.

## Project Structure
- `lib/core/` — `config/`, `constants/`, `theme/`, `database/`, `widgets/`, `services/`, `router/`, `localization/`, `models/`, `bloc/`
- `lib/features/<feature>/` — `data/` (repositories), `logic/` (BLoCs/Cubits), `presentation/` (`screens/`, `widgets/`)
- `lib/l10n/` — `app_en.arb`, `app_fr.arb`, `app_ar.arb` and generated `app_localizations*.dart`

## Quick Start
1. Generate localizations & run the Flutter app:
   ```powershell
   flutter pub get
   flutter gen-l10n
   flutter run
   ```
2. Run tests:
   - Flutter: `flutter test`
