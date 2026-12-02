# Development guide

Technical details for working on the app. New here? Start with the [README](../README.md).

The app is a client of the [HioBuy Store](https://github.com/hiobuy/open-source-store) API (the "website repo": API, website and admin console). You only need the website repo locally to run your own API (`npm run dev:api`) or to sync help center / agreement content; the sync scripts expect it as a sibling folder `../open-source-store`.

## Prerequisites

- [FVM](https://fvm.app). The SDK is pinned in `.fvmrc` (3.47.9). Run `fvm use` once in this folder (downloads the SDK and links it to `.fvm/`), then always use `fvm flutter ...` / `fvm dart ...`; do not use a global Flutter.
- Xcode (iOS 15+) and/or the Android SDK (minSdk 26).

## Run

```sh
fvm flutter pub get
OPENAPI_OFFLINE=1 tool/gen_api.sh        # once after cloning, see "API client codegen"
fvm flutter run                          # local API (debug default)
fvm flutter run --dart-define=ENV=prod   # prod API, locked for this build
```

No config files are needed. The API environment is resolved in `lib/app/env.dart`:

| Environment | API and site origin |
| --- | --- |
| `local` | `http://127.0.0.1:8787` (`npm run dev:api` in the website repo). On Android the emulator host `http://10.0.2.2:8787` is used automatically |
| `prod` | `https://store.demo.hiobuy.com`, the public demo store. Change it to your own domain before releasing. Requests go to `<origin>/api/...` (the generated client paths start with `/api`) |

To add `staging`, append one `EnvPreset` in `environmentPresets` (https only). The app name defaults to `defaultAppName` in `lib/app/env.dart`; `--dart-define=APP_NAME=...` overrides it.

Selection order:

1. `--dart-define=ENV=<name>` at compile time. An unknown name fails at startup; the in-app switcher is locked.
2. Debug / profile builds only: the environment picked in the in-app switcher (saved in prefs).
3. Default: `local` in debug / profile, `prod` in release.

One-off custom target: `--dart-define=API_BASE_URL=https://api.example.com --dart-define=SITE_ORIGIN=https://example.com` (both, not together with `ENV`; environment name `custom`, locked).

**Release safety:** a release build must resolve to `https://` API and site origins, otherwise the app throws at startup (so `ENV=local` or an http custom URL cannot ship).

**Sessions are per environment.** The token lives in secure storage under `session_token_<env>`, so a local token is never sent to prod, and switching back restores that environment's session.

**In-app switcher (debug / profile only, never in release):** the Me tab ends with a muted line like `local · 127.0.0.1:8787 · v1.0.0+1`. Tap it to list the environments (with their API URLs), pick one, and the app restarts in-process (new `ProviderScope`: dio, session, router and caches reset, back to `/`) and shows a toast. When `ENV` / `API_BASE_URL` was set at compile time the sheet shows the environment as locked.

- A physical device needs your machine's LAN IP, which is not covered by the cleartext rules below: use `ENV=prod`, the simulator / emulator, or an https tunnel with `API_BASE_URL` + `SITE_ORIGIN`.
- `SITE_ORIGIN` is the website's origin. The app builds the links that server emails contain from it (`<SITE_ORIGIN>/login?verified=1`, `<SITE_ORIGIN>/auth/reset-password`) and loads the Turnstile widget with it as the page's base URL. The API only accepts a `callbackURL` / `redirectTo` on its own origin or one listed in its `CLIENT_API_ORIGINS` setting, so it equals the API origin in every preset.

### VS Code

`.vscode/launch.json` has "App (local API)" and "App (prod API)", and `.vscode/settings.json` points the Dart extension at the FVM SDK (`.fvm/versions/3.47.9`, created by `fvm use`).

### Release builds

No flags are needed (the release default is `prod`; the checks above apply):

```sh
fvm flutter build ipa
fvm flutter build appbundle
# optionally: --obfuscate --split-debug-info=build/symbols
```

Use your own bundle ID, Apple team and Android upload key (see the README's "Make it your own").

Android release signing reads `android/key.properties` (gitignored):

```properties
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=/absolute/path/to/upload.jks
```

Create the keystore once with `keytool -genkeypair -keystore upload.jks -storetype PKCS12 -alias upload -keyalg RSA -keysize 2048 -validity 10000` and keep it (and its password) outside the repo and backed up: Google Play only accepts updates signed with the same upload key. Without `key.properties`, release builds are signed with the debug key, which is fine for local testing but cannot be published. Never commit keystores, `key.properties` or passwords.

`swift tool/store_screenshots/compose.swift <captures dir> <output dir>` turns iPhone 17 Pro simulator captures (named as in the script's `shots` list) into framed App Store images in the 6.3" and 6.9" sizes.

## Local API over plain http

Only debug builds may talk http, and only to local addresses:

- Android: `android/app/src/debug/` adds a network security config that allows cleartext for `10.0.2.2`, `127.0.0.1` and `localhost`. It lives in the debug source set, so release builds keep Android's default (no cleartext).
- iOS: `Info.plist` sets `NSAppTransportSecurity > NSAllowsLocalNetworking` (local addresses only, App Store safe). `NSAllowsArbitraryLoads` is not set. A LAN IP such as `192.168.x.x` is not covered by either rule; use the simulator / emulator, or an https tunnel, for a physical device.

## Architecture

```
lib/
  app/        bootstrap, environments (env.dart), router, restart
  core/       api (dio, envelopes, error mapping, idempotency), currency, l10n, prefs, session, theme, ui (toast, in-app browser)
  shared/     shared widgets and the paginated list
  features/   one folder per area: home, search, product, cart, checkout, payment, wallet, forwarding, ...
  gen/        generated API client (not committed, see below)
assets/       brand, fonts, illustrations, translations (l10n/), help center and agreement content
tool/         codegen, translation checks, content sync, store screenshots
test/         unit, widget and golden tests
```

Stack: Riverpod 3 (with riverpod_generator), go_router with typed routes (go_router_builder, a 4-tab `StatefulShellRoute`), dio, swagger_parser + retrofit + freezed for the API client, flutter_secure_storage (session token only), shared_preferences, easy_localization, cached_network_image, flutter_custom_tabs (Stripe Checkout and other browser flows) and webview_flutter (Turnstile only). Toasts go through `AppToast` (`lib/core/ui/app_toast.dart`), the only place that uses flutter_easyloading.

Rules:

- **The server is authoritative.** Prices, freight quotes, payable amounts and eligibility come from the API (`POST /api/cart/preview`, purchase order previews, shipping quotes). The app never computes a charge.
- **Money** is integer minor units; the currency always comes from the response, never inferred. CNY reference prices are converted with the rates from `GET /api/exchange-rates` for display only.
- **Envelopes**: business JSON is `{ data, requestId }` / `{ error: { code, message, details }, requestId }`. `lib/core/api/api_error_mapper.dart` turns them into typed failures; the server `message` is shown as returned, and only failures without one (network, timeout, unknown) use the app's translated fallback text.
- **Idempotency**: retries of shipment creation and wallet payments reuse the same `Idempotency-Key` (`lib/core/api/idempotency.dart`); submit buttons block double taps; after a timeout, query the state instead of resubmitting.
- **Payments**: a Stripe success redirect is not proof of payment. The app shows "Processing" and polls the payment status; a bank transfer receipt does not credit the wallet until staff approve it.
- **IDs**: internal IDs, display numbers (`PKG-` / `SHP-` / `PO-`) and remote IDs are kept separate.
- **Navigation**: pages take IDs in the path / query and load their own data (so deep links work); pick-and-return flows use `push<T>()` / bottom sheets with `pop(value)`; shared state (session, cart badge, balance, locale, currency) lives in providers, and writes `ref.invalidate(...)` the related ones. No event bus or `GlobalKey`s between pages. The sign-in gate is a go_router `redirect` (`/login?from=…`).
- **Sizing**: designs are 390 pt wide. `lib/core/theme/scale.dart` scales by `(screenWidth / 390).clamp(0.85, 1.0)`; use `.sp` for font sizes and `.w` for spacing inside `build()` only. System text size is respected up to 1.3×. Portrait only.
- **White label**: brand name, logo, colors and API origins come from `lib/app/env.dart`, `lib/core/theme/` and `assets/brand/`, never hard-coded in widgets.
- **Follow the website**: screens follow the website's mobile flow and the server's business rules; don't add app-only behavior the API does not support.

## API client codegen

`lib/gen/` is generated from the API's OpenAPI spec by swagger_parser (dio + retrofit + freezed). Do not edit it. It is **not committed** (about 18 MB): after cloning, or whenever `tool/openapi.json` changes, run `OPENAPI_OFFLINE=1 tool/gen_api.sh` before building. Only the spec snapshot `tool/openapi.json` is versioned.

To update the snapshot after API changes:

```sh
npm run dev:api            # website repo, terminal 1: local API on 127.0.0.1:8787
tool/gen_api.sh            # this repo, terminal 2: downloads the spec, regenerates lib/gen
```

`tool/gen_api.sh [spec-url]` (or `OPENAPI_URL`; `DART_CMD=dart` replaces the default `fvm dart` where the SDK is already on PATH, as in CI) downloads the spec into `tool/openapi.json`, runs `tool/prepare_spec.dart` (English client names for the spec's Chinese tags, flattens `allOf` schemas that redefine a property), then swagger_parser and build_runner. `OPENAPI_OFFLINE=1 tool/gen_api.sh` regenerates from the snapshot without a running API. Config: `swagger_parser.yaml`.

There is no automatic check that the snapshot matches the API: after a change to customer-facing endpoints in the website repo, refresh and commit `tool/openapi.json`.

## Other codegen

Generated Riverpod providers and typed routes (`*.g.dart`) are committed; regenerate them after changing annotated code:

```sh
fvm dart run build_runner build -d
```

## Content synced from the website

Help center articles (`assets/help_center/`) and the agreements the app links to (`assets/agreements/`) are copies of the website's local content. To refresh them from the website repo:

```sh
fvm dart run tool/sync_help_center.dart   # needs cwebp (brew install webp)
fvm dart run tool/sync_agreements.dart
```

Both read `../open-source-store` by default; set `STORE_REPO=<path>` to use another checkout.

## Check

```sh
fvm dart format --output=none --set-exit-if-changed lib test tool
fvm flutter analyze
fvm dart run tool/check_l10n.dart
fvm flutter test
```

Golden tests (`test/goldens/`) use alchemist's CI mode (text drawn as blocks, no shadows), so the PNGs in `test/goldens/ci/` are identical on every OS. After an intended UI change, update them with `fvm flutter test --update-goldens test/goldens`.

`test/core/api/live_api_smoke_test.dart` talks to a real local API and is skipped unless you run it with the API up:

```sh
API_SMOKE=1 fvm flutter test test/core/api/live_api_smoke_test.dart
```

## Translations

Copy lives in `assets/l10n/<locale>.json` (flat, English source keys, `en` plus 11 locales, insertion order, 2-space indent). Use `'Key'.tr()` / `.plural()` with **string literals**; dynamic values go through `namedArgs`.

- `fvm dart run tool/check_l10n.dart` (CI, exit 1 on errors): every key used in `lib/` exists in `en.json`; every locale has every `en.json` key with the same `{placeholder}` names; files are valid JSON without duplicate keys. Warnings (exit 0): unused `en.json` keys, keys only present in another locale, `.tr()` calls whose key is not a literal.
- It reads keys from string literals before `.tr(` / `.plural(` (also across lines, adjacent literals, `(a ? 'x' : 'y').tr()`, and inside `${...}`), and from top level `tr('…')`. For keys that are not literals at the call site (for example `fallbackKey.tr()` in `lib/core/api/api_failure.dart`) list them in a comment, anywhere in `lib/`, within three lines above the call: `// l10n-keys: "Key one", "Key two"` (JSON-quoted).
- `fvm dart run tool/extract_l10n.dart [--dry-run]` appends keys used in code but missing from `en.json` (value = key), then prints, per locale, the keys still needing a translation. It never writes translations itself: add real ones to the 11 other files by hand or through your translation workflow.
- The parsing logic is unit-tested in `test/tool/`.

## CI

`.github/workflows/ci.yml` runs on every pull request, on pushes to `main` and on manual dispatch:

- `check` (Linux): `pub get`, format check, `OPENAPI_OFFLINE=1 tool/gen_api.sh` (with `DART_CMD=dart`; the script defaults to `fvm dart` for local use), `flutter analyze`, `tool/check_l10n.dart`, `flutter test`, `flutter build apk --debug`. The Flutter version comes from `.fvmrc`.

## Sign-in screens and Turnstile

Email + password only (no code login, no two-step verification). "Continue with Google" is hidden behind `kGoogleSignInAvailable = false` in `lib/features/auth/google_sign_in.dart`, because the API only supports Google's browser redirect flow, not native sign-in. Auth calls are in `lib/features/auth/data/auth_repository.dart`; `GET /api/security/public` decides whether the Turnstile box shows (`securityConfigProvider`).

Turnstile renders in a WebView (`lib/features/auth/widgets/turnstile_field.dart`) loaded with `baseUrl` = the environment's site origin, because the widget checks the page hostname against the site key's allowed hostnames:

- In production the Turnstile site key's hostname list must include the environment's site origin host (the key the website already uses satisfies this when the site and the app share a domain).
- Locally Turnstile is off unless configured. To test the box, set Cloudflare's always-pass test pair in the website repo's `.dev.vars`: `TURNSTILE_SITE_KEY=1x00000000000000000000AA`, `TURNSTILE_SECRET_KEY=1x0000000000000000000000000000000AA`. The test key accepts any hostname.
- If the widget cannot load (offline, key rejected) the screen shows "The security check couldn't load" with a retry; the submit button stays disabled until a token arrives.

Local accounts: sign-up emails are not sent; read them from the local API's `GET /api/dev/mailbox?email=<address>` (non-production only) and open the `url` to verify the address.
