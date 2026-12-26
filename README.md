# Nabih POS

An Arabic RTL point-of-sale (POS) Android application built with **Flutter**, **Dart 3**, and **Material 3**. Designed for fast direct and delivery sales with hands-free voice order entry, high-DPI thermal receipt rendering, ESC/POS printing, and PDF export.

![Flutter](https://img.shields.io/badge/Flutter-Stable-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.13%2B-0175C2?logo=dart&logoColor=white)
![Android](https://img.shields.io/badge/Android-API%2023%E2%80%9335-3DDC84?logo=android&logoColor=white)
![Material 3](https://img.shields.io/badge/UI-Material%203-5D5F5F)
![CI](https://img.shields.io/badge/Build-GitHub%20Actions-2088FF?logo=githubactions&logoColor=white)

---

## Key Features

- **Clean First Run (Zero Sample Data)** — Starts completely empty with no pre-filled categories, products, customers, orders, or store info. Every screen includes focused empty states guiding first-time setup.
- **Arabic RTL with Latin Numerals** — Full RTL layout using **Cairo** for Arabic typography and **Outfit** (`tabular-nums`) for prices, weights, quantities, dates, and invoice numbers. Phone and invoice numbers are isolated as LTR.
- **Material 3 Light Design System** — Manually defined neutral light `ColorScheme` (no `fromSeed`), collapsing frosted-glass `SliverAppBar` (`84px → 54px`), floating icon-only glassmorphic bottom navigation bar, floating POS cart summary bar, and top dark overlay snackbars.
- **Direct & Delivery Workflows** — Switch seamlessly between **Direct Sale** and **Delivery** inside checkout. Delivery mode surfaces the smart customer picker and quick delivery fee chips (`0`, `15`, `20`, `25`, `30`), keeping direct sales ultra-fast.
- **Weight & Piece Pricing** — Sell products either **by weight** (grams / kilograms or by target currency amount) or **by piece** (integer quantities with automatic cart row merging).
- **Direct Voice Order Entry** — Tap the header mic icon on the POS screen for immediate listening (`ar_EG` with Arabic fallback). A dark floating capsule displays animated neutral equalizer bars and live transcription with no popup dialog or text field. Supports multi-item Egyptian colloquial phrases in a single sentence (both `quantity → item` and `item → quantity` orders) with a single-session execution lock to prevent duplicate additions.
- **Canvas Receipt Engine & Code 39 Barcodes** — Two-pass `dart:ui` Canvas renderer supporting **58mm (`384px`)** and **80mm (`576px`)** rolls at **2× Retina** for in-app preview and pure **1× black & white** for printing, including real Code 39 barcodes and double-bordered totals.
- **ESC/POS Thermal Printing & PDF Export** — Print wirelessly via **Classic SPP** or **BLE GATT** (supporting 4 standard thermal printer service UUIDs with writable fallback and chunked writes) in either **Raster** mode (pixel-accurate Arabic & barcode output) or **CP864** text mode (IBM CP864 Arabic shaping). Also supports printing/sharing receipts as sized PDF files.
- **100% Offline Local Storage** — Instant, silent JSON persistence using `SharedPreferences` (`nabih_pos_state_v3`).

---

## App Structure (5 Tabs)

| Tab | Icon | Purpose |
| --- | --- | --- |
| **POS** | `point_of_sale` | Category filter chips, grouped product catalog, direct voice order button, and floating cart summary bar. |
| **Items** | `inventory_2` | Manage categories and products (weight or piece pricing) with category filters. |
| **Customers** | `contacts` | Google Contacts-style customer directory grouped alphabetically with deterministic avatars, quick dial (`tel:`), notes, and one-tap order linking. |
| **Orders** | `receipt_long` | Chronological order history with invoice badges, order type, customer info, item summaries, receipt preview, thermal reprint, and PDF export. |
| **Settings** | `settings` | Compact two-card hub for **Thermal Printer** settings (discovery, connect/disconnect, 58mm/80mm, Raster/CP864, test receipt) and **Shop Info** (name, phone, footer text). |

---

## Automated APK Build (GitHub Actions)

This repository intentionally contains **text-only source files** (no binary Gradle wrappers, images, or bundled font files).

Every push to `main` (or manual trigger via **Actions → Build Nabih POS APK → Run workflow**) automatically:
1. Sets up **Java 17** and the latest stable **Flutter** SDK.
2. Generates Android project scaffolding (`flutter create --platforms=android --org com.nabih --project-name nabih_pos .`).
3. Restores the custom `android/app/src/main/AndroidManifest.xml`.
4. Configures `applicationId = "com.nabih.pos"`, `compileSdk = 35`, `minSdk = 23`, and `targetSdk = 35`.
5. Runs `flutter pub get`, `flutter analyze`, and `flutter build apk --release`.
6. Uploads the signed release APK artifact named **`nabih-pos-release-apk`**.

### Local Build

```bash
cp android/app/src/main/AndroidManifest.xml /tmp/AndroidManifest.xml
flutter create --platforms=android --org com.nabih --project-name nabih_pos .
cp /tmp/AndroidManifest.xml android/app/src/main/AndroidManifest.xml
flutter pub get
flutter analyze
flutter build apk --release
```

> Update `applicationId`, `compileSdk` (`35`), `minSdk` (`23`), and `targetSdk` (`35`) in the generated `android/app/build.gradle.kts` (or `build.gradle`) to match CI builds.

---

## Project Layout

```text
nabih_pos/
├── .github/workflows/build-apk.yml
├── android/app/src/main/AndroidManifest.xml
├── analysis_options.yaml
├── pubspec.yaml
└── lib/
    ├── main.dart
    ├── core/
    │   ├── theme/app_theme.dart
    │   └── utils/formatters.dart
    ├── models/pos_models.dart
    ├── providers/pos_provider.dart
    ├── services/
    │   ├── receipt_canvas_service.dart
    │   ├── storage_service.dart
    │   ├── thermal_printer_service.dart
    │   ├── voice_input_service.dart
    │   └── voice_order_parser.dart
    ├── widgets/
    │   ├── chrome_widgets.dart
    │   └── common_ui.dart
    ├── screens/
    │   ├── customers_screen.dart
    │   ├── home_shell.dart
    │   ├── items_screen.dart
    │   ├── orders_screen.dart
    │   ├── pos_screen.dart
    │   └── settings_screen.dart
    └── sheets/
        ├── add_cart_item_sheet.dart
        ├── catalog_sheets.dart
        ├── checkout_sheet.dart
        ├── customer_sheets.dart
        ├── order_detail_sheet.dart
        └── settings_sheets.dart
```

---

## Key Packages

| Package | Version | Role |
| --- | --- | --- |
| `material_ui` | `^1.11.1` | Material 3 widgets and localization delegates |
| `provider` | `^6.1.6` | State management (`ChangeNotifier`) |
| `shared_preferences` | `^2.5.6` | Local JSON persistence |
| `google_fonts` | `^9.0.0` | Cairo (Arabic) and Outfit (numeric) webfonts |
| `material_symbols_icons` | `^4.2960.0` | Rounded Material Symbols icons |
| `speech_to_text` | `^7.5.0` | On-device Arabic voice recognition |
| `permission_handler` | `^12.0.3` | Runtime microphone and wireless printer permissions |
| `url_launcher` | `^6.3.3` | Native phone dialer integration (`tel:`) |
| `pdf` / `printing` | `^3.14.0` / `^6.0.0` | Sized thermal PDF export and system print/share |
| `print_bluetooth_thermal` | `^1.2.5` | Classic SPP ESC/POS thermal printing |
| `flutter_blue_plus` | `1.36.8` | BLE GATT thermal printer discovery and printing |

---

## Android Permissions

- `INTERNET` — Load Google Fonts when online (graceful fallback offline).
- `RECORD_AUDIO` — Direct voice order input from the POS header.
- Wireless printer permissions (`BLUETOOTH`, `BLUETOOTH_ADMIN`, `ACCESS_FINE_LOCATION` up to Android 11; `BLUETOOTH_SCAN` with `neverForLocation` and `BLUETOOTH_CONNECT` on Android 12+).
- `<queries>` declarations for `tel:` dialing and Android 11+ `android.speech.RecognitionService`.

---

## Privacy & Data

All store settings, categories, products, customers, and order records are stored strictly on-device inside local storage (`SharedPreferences`). No backend server or cloud sync is used.
