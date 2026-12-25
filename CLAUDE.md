# BookHive

Flutter app with a Supabase database. See `README.md` for the structure, setup and test commands.

## Skills
- Before writing, changing or reviewing Dart or Flutter code, load the matching skill with the Skill tool (`dart:*`, `flutter:*` or `flutter-ai-skills:*`).
- Load only the skills the task needs. When two cover the same topic, one is enough.
- Name the skills used in the final message.
- If a skill disagrees with this project's code or this file, follow the project. Do not add or swap packages because a skill suggests it.

## Project choices
- State: `flutter_bloc`. Navigation: `go_router`. Dependencies: `get_it`. Backend: `supabase_flutter`. Firebase is only used for push messages.
- Features live in `lib/features/<feature>/` with `data/`, `logic/` and `presentation/`.
- Every text shown to readers goes in all three files: `app_en.arb`, `app_fr.arb` and `app_ar.arb` in `lib/l10n/`. Arabic is right-to-left.
