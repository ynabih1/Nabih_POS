# Nabih POS

An Arabic RTL point-of-sale Android app built with **Flutter**, **Dart 3**, and **Material 3** — combining direct and delivery sales, hands-free voice order entry, ESC/POS thermal printing, and PDF receipt export.

![Flutter](https://img.shields.io/badge/Flutter-Stable-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.13%2B-0175C2?logo=dart&logoColor=white)
![Android](https://img.shields.io/badge/Android-API%2023--36-3DDC84?logo=android&logoColor=white)
![Material 3](https://img.shields.io/badge/UI-Material%203-5D5F5F)
![CI](https://img.shields.io/badge/Build-GitHub%20Actions-2088FF?logo=githubactions&logoColor=white)

## Highlights

- **Material 3 RTL Interface** — Manually defined light palette, collapsing frosted-glass headers, icon-only floating bottom navigation, and Arabic typography (**Cairo**) paired with tabular Latin numerals (**Outfit**).
- **Direct & Delivery Sales** — Fast direct checkout or delivery mode with customer linking, delivery fee presets, and optional paid/change calculation.
- **Flexible Pricing** — Sell items by weight (grams/kg or target currency amount) or by piece with automatic cart quantity merging.
- **Direct Voice Input** — One-tap `ar_EG` multi-item recognition from the POS header through a minimal floating waveform capsule with single-session duplicate protection.
- **Receipt Engine & Thermal Printing** — Two-pass Canvas renderer (`58mm` / `80mm`, Code 39 barcodes, 2× preview & 1× print), wireless ESC/POS output (**Raster** & **CP864** via Classic SPP / BLE), and sized PDF sharing.
- **Clean & Offline-First** — Starts with zero sample data and stores all records locally on-device using `SharedPreferences`.

## Screens

`POS` · `Items` · `Customers` · `Orders` · `Settings`

## Build & CI

This repository stores **text-only source files** (no binary Gradle wrappers, images, or bundled fonts). Pushing to `main` or triggering **Actions → Build Nabih POS APK** automatically generates Android scaffolding, preserves `AndroidManifest.xml`, runs `flutter analyze`, and uploads the release APK artifact (`nabih-pos-release-apk`).

**Android target:** `com.nabih.pos` · `compileSdk 36` · `targetSdk 35` · `minSdk 23` · Java 17

### Local Build

```bash
cp android/app/src/main/AndroidManifest.xml /tmp/AndroidManifest.xml
flutter create --platforms=android --org com.nabih --project-name nabih_pos .
cp /tmp/AndroidManifest.xml android/app/src/main/AndroidManifest.xml
flutter pub get && flutter analyze && flutter build apk --release
```

## Tech Stack

Flutter · Dart 3 · Material 3 (`material_ui`) · Provider · SharedPreferences · Google Fonts (`Cairo` & `Outfit`) · `material_symbols_icons` · `speech_to_text` · `permission_handler` · `url_launcher` · `pdf` / `printing` · ESC/POS (`Raster` & `CP864`)
