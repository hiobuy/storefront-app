# Project Collaboration Guide

This repo is the Hiobuy customer app: a Flutter, shopping-first iOS / Android client of the HioBuy Store public/customer API. The API, website and admin console live in the separate website repo (`open-source-store`, expected next to this one as `../open-source-store`). Overview: `README.md`; technical details: `docs/development.md`.

## Rules

- The app only calls the public/customer API. It never talks to HioBuy directly and never computes authoritative prices; payable amounts, quotes and eligibility come from the server.
- Flutter runs **only through FVM** (`fvm flutter ...`, `fvm dart ...`), pinned in `.fvmrc`. Never use or modify a global Flutter / Dart SDK, and do not bump the pinned version without approval. CI reads the same `.fvmrc`.
- Commands: `fvm flutter pub get`; `OPENAPI_OFFLINE=1 tool/gen_api.sh` (regenerate `lib/gen/` from the snapshot); `fvm dart run build_runner build -d`; `fvm flutter analyze`; `fvm flutter test`; `fvm dart run tool/check_l10n.dart`; `fvm dart format --output=none --set-exit-if-changed lib test tool`; run with `fvm flutter run` (local API by default, started with `npm run dev:api` in the website repo; `--dart-define=ENV=prod` for production; debug builds also have an in-app environment switcher in the Me tab). No config files: environments live in `lib/app/env.dart`.
- `lib/gen/` (API client) is generated, gitignored and must not be edited; the OpenAPI snapshot `tool/openapi.json` **is** committed. When the website repo changes customer-facing endpoints or their schemas, refresh the snapshot with `tool/gen_api.sh` against a local `npm run dev:api` and commit it. There is no automatic cross-repo drift check.
- Help center and agreement content is copied from the website repo with `tool/sync_help_center.dart` / `tool/sync_agreements.dart` (`STORE_REPO=<path>` overrides `../open-source-store`).
- Copy lives in `assets/l10n/*.json` (English source keys, 12 locales, `'…'.tr()` with literal keys). Add every new key to all 12 files; `tool/check_l10n.dart` enforces it (`tool/extract_l10n.dart` appends new keys to `en.json`).
- The app follows the website's mobile flow and the server's business rules; do not invent app-only features.
- Never commit `build/`, `.dart_tool/`, `.fvm/`, or real release configs / signing material.

## Verification

Run `fvm flutter analyze`, `fvm flutter test`, `fvm dart run tool/check_l10n.dart` and the `dart format` check (CI in `.github/workflows/ci.yml` runs the same); regenerate `lib/gen/` first if `tool/openapi.json` changed. In the final response, state what changed, verification results, and remaining limitations.
