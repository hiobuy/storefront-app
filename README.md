# HioBuy Store App

![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-2563EB?style=flat-square)
![Flutter 3.47.9](https://img.shields.io/badge/Flutter-3.47.9-02569B?style=flat-square&logo=flutter&logoColor=white)
![iOS 15+](https://img.shields.io/badge/iOS-15%2B-000000?style=flat-square&logo=apple&logoColor=white)
![Android 8+](https://img.shields.io/badge/Android-8%2B-3DDC84?style=flat-square&logo=android&logoColor=white)

English | [简体中文](README.zh-CN.md)

**An open-source iOS & Android shopping app for your own cross-border buying-agent business.**

This is the native mobile companion of [HioBuy Store](https://github.com/hiobuy/open-source-store). Your customers can shop Taobao, 1688, Weidian and Dewu (POIZON) in their own language and currency, pay, and then have their parcels stored, combined and shipped abroad from a China warehouse. Fork it, put your own name, logo and server address in it, and publish it to the App Store and Google Play as your own app.

> **You need a backend.** The app is only the customer-facing client. Products, prices, orders, payments and shipping all come from a [HioBuy Store](https://github.com/hiobuy/open-source-store) server, which you deploy yourself (it runs on Cloudflare Workers). You can try the app against the public demo server first.

## Screenshots

| Home | Search | Product | Cart |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/home.jpg" width="200" alt="Home"> | <img src="docs/screenshots/search.jpg" width="200" alt="Search results"> | <img src="docs/screenshots/product.jpg" width="200" alt="Product page"> | <img src="docs/screenshots/cart.jpg" width="200" alt="Cart"> |

## What your customers can do

- **Shop China's marketplaces**: search Taobao, 1688, Weidian and Dewu (POIZON) by keyword or product link. Photo search supports Taobao, 1688 and Weidian. Browse categories and see product photos, options and prices converted to your currency.
- **Buy in one place**: one cart across all shops, favorites and browsing history, "Fill & Buy" for items not found in search, and purchase orders they can follow from payment to warehouse.
- **Ship worldwide**: get a personal China warehouse address, see the parcels that arrived, combine them into one shipment, estimate international freight and pay for it.
- **Manage their account**: wallet with Stripe and bank-transfer top-ups, address book, messages, help center, and 12 languages (including right-to-left Arabic) with a currency switcher.

Prices, freight quotes and payments are always calculated by your server; the app never decides how much a customer pays.

## Try it in 10 minutes

You need a Mac (for iOS; Windows or Linux works for Android only) with:

1. [FVM](https://fvm.app/documentation/getting-started/installation) — installs the exact Flutter version this project uses, so you do not have to install Flutter yourself.
2. [Xcode](https://developer.apple.com/xcode/) for the iPhone simulator, and/or [Android Studio](https://developer.android.com/studio) for the Android emulator.

Then, in a terminal:

```sh
git clone https://github.com/hiobuy/storefront-app.git
cd storefront-app

fvm use                             # downloads the pinned Flutter version for this project
fvm flutter pub get                 # downloads the app's packages
OPENAPI_OFFLINE=1 tool/gen_api.sh   # generates the API client code (needed once after cloning)

# start an iPhone simulator or Android emulator, then:
fvm flutter run --dart-define=ENV=prod
```

`ENV=prod` connects the app to the public demo store, so you can look around without running any server. Run `fvm flutter doctor` if something is missing on your machine.

To work against your own server running on your computer, start the API in the [HioBuy Store](https://github.com/hiobuy/open-source-store) repo with `npm run dev:api`, then run `fvm flutter run` without the `ENV` flag.

## Make it your own

Everything you normally change before publishing is in a few places:

| What | Where |
| --- | --- |
| Your server address | `lib/app/env.dart`: change the `prod` entry's `apiBaseUrl` and `siteOrigin` to your store's domain (must be `https://`) |
| App name | `ios/Runner/Info.plist` (`CFBundleDisplayName`, `CFBundleName`), `android/app/src/main/AndroidManifest.xml` (`android:label`), and `defaultAppName` in `lib/app/env.dart` |
| Bundle ID / application ID | Android: `com.hiobuy.app` in `android/app/build.gradle.kts` (`namespace`, `applicationId`) and the `MainActivity.kt` package folder. iOS: `com.yunliantiao.jiyunAppClient` in `ios/Runner.xcodeproj` (or Xcode → Runner → Signing & Capabilities). It must be unique to you |
| App icon and splash screen | Replace the images in `tool/brand/`, then run `fvm dart pub global activate flutter_launcher_icons`, `fvm dart pub global run flutter_launcher_icons` and `fvm dart run flutter_native_splash:create` |
| Logo inside the app | `assets/brand/` |
| Colors | `lib/core/theme/app_colors.dart` (the brand orange is `#FF6A00`) |
| Texts and translations | `assets/l10n/<language>.json` |

If your server uses Cloudflare Turnstile on sign-in, its site key must allow your `siteOrigin` domain; see [Sign-in screens and Turnstile](docs/development.md#sign-in-screens-and-turnstile).

## Documentation

- [Development guide](docs/development.md) — environments, API client generation, tests, translations, CI and sign-in details.
- [AGENTS.md](AGENTS.md) — rules for AI coding assistants working on this repo.
- [HioBuy Store](https://github.com/hiobuy/open-source-store) — the backend, website and admin console.

## Contributing

Issues and pull requests are welcome. Before opening a pull request, run the same checks as CI:

```sh
fvm dart format --output=none --set-exit-if-changed lib test tool
fvm flutter analyze
fvm dart run tool/check_l10n.dart
fvm flutter test
```

## License

[Apache License 2.0](LICENSE).
