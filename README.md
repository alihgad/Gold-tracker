# Gold Tracker

Gold Tracker is an offline-first Flutter app for recording personal physical gold holdings in Egypt. It uses Egyptian pounds (EGP), supports 24K, 21K and 18K gold, and stores ledger data on the device. There is no account or required backend.

The project is still in progress. `TASKS.md` is the completion checklist. Host implementation is present for ledger, analytics, pricing contracts, and backup validation, but release gates remain open for provider rights/live behavior, device lock lifecycle, complete export/restore and transfer verification, the Android restart probe, and iOS evidence. This README does not represent release approval.

## Current app behavior

- Record purchases and sales by weight and karat. Enter a final total or a per-gram amount; review the calculated total and sale allocation before saving.
- Correct and remove transactions, filter history, and review Home and Portfolio totals. Ledger order is by event time, then stable transaction ID. A historical sale may be entered after holdings are fully sold if a purchase exists; the whole resulting history is validated before commit.
- Monetary values are stored as integer piastres and weight as integer milligrams. Cost allocation uses per-karat weighted average cost and deterministic half-up rounding.
- Home and Portfolio remain usable without a price quote. Unavailable valuation stays marked unavailable and does not erase realized gain or loss.
- English and Arabic interfaces are provided. Arabic uses right-to-left layout; amounts accept supported Arabic digits and decimal separators.
- The four fixed bottom destinations are Home, Portfolio, Transactions, and Analytics. Settings opens from a gear in each root AppBar and has its own backable route. At narrow widths or large text the bottom destinations use equal-width icon-only controls with localized tooltips.

Price feeds are currently disabled. Daleelak and Qintar are candidate sources with credit links in the UI, but provider rights, traffic limits, timestamp semantics and buy/sell direction have not all passed the approval gate. With no approved source, the app does not fetch live prices; valuation remains unavailable for held gold unless an eligible local quote is present.

## Outstanding checklist gates

The remaining open IDs in `TASKS.md` are T25–T31 (trade UI evidence and Android offline restart), T34–T35 (provider eligibility/approval), T38–T39 (Prices UI and disabled/failure states), T44–T47 (native lock lifecycle and device checks), T49–T59 (export/restore dependencies, transfer verification, full regression, accessibility, Android/iOS evidence and release review). Completed host implementation does not close dependent device, provider-rights or release evidence gates.

## Requirements

- Flutter stable 3.47.7 and Dart 3.13.5 were used for the recorded host verification.
- Android builds require the Android SDK and a Java/Gradle toolchain supported by the installed Flutter/Gradle configuration. The recorded Android setup used SDK 36, Gradle 9.3.1, Android Gradle Plugin 9.1.0, Kotlin 2.4.0 and JDK 25.
- iOS builds require macOS and Xcode. This project has no recorded iOS build or device result.

Check a local setup with:

```sh
flutter --version
flutter doctor -v
flutter devices
```

## Setup and verification

From the repository root:

```sh
flutter pub get --enforce-lockfile
dart format lib test integration_test
flutter analyze
flutter test --no-pub --reporter expanded
```

Focused offline and UI tests:

```sh
flutter test --no-pub test/app/offline_journey_test.dart
flutter test --no-pub test/features/ledger/presentation/presentation_test.dart
flutter test --no-pub test/app/navigation_test.dart
```

The host offline journey uses a temporary, isolated SQLite database. It exercises a purchase, stable-ID correction, another purchase, a sale, database close/reopen, and persisted history, cost and realized-result checks without quotes or network requests.

For native SQLite integration tests on a connected device:

```sh
flutter test integration_test -d DEVICE_ID
```

Local debug builds (not release signing):

```sh
flutter build apk --debug
flutter build ios --no-codesign # macOS with Xcode only
```

Recorded host gates passed before the latest navigation update: `dart format lib test integration_test` (80 files, 0 changes), `flutter analyze --no-pub` (no issues), `flutter test --no-pub --reporter expanded` (94 passed), and `git diff --check` (exit 0; CRLF warnings only). Re-run after the current shell/settings updates. An Android debug APK build succeeded; the final isolated two-process trade probe is still pending. No iOS build evidence is available. Debug builds and host tests do not establish release readiness.

## Isolated Android process-restart probe

`integration_test/trading_probe.dart` is a standalone debug entrypoint patterned after `integration_test/mobile_process_probe.dart`. It uses real Android SQLite and synthetic ledger inputs only. It writes to the dedicated app-private path `ApplicationSupport/t31_offline_trade_probe/journey-v2.db`; it does not open the production ledger database or contact a price provider.

Build and install the probe target on a connected Android device, then launch it:

```sh
flutter build apk --debug -t integration_test/trading_probe.dart
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell monkey -p com.example.gold_tracker 1
```

The first launch should log `GOLD_T31_SEED_OK`. Stop the application process, then launch the same installed APK again:

```sh
adb shell am force-stop com.example.gold_tracker
adb shell monkey -p com.example.gold_tracker 1
```

The second process should log `GOLD_T31_RELAUNCH_OK` and `GOLD_T31_VERIFY_OK`. A failed probe logs `GOLD_T31_FAILED`. For a repeat run, clear only the isolated `t31_offline_trade_probe` directory; do not remove the normal Gold Tracker database. Device commands and results must be recorded separately from host tests.

## Architecture and data

The app uses Flutter Material 3, Riverpod without code generation, GoRouter, SQLite through sqflite, Flutter ARB localization, and feature-based layers:

- `lib/features/ledger/domain` contains immutable trade types, decimal bounds, replay, validation, cost allocation and quote-based projection.
- `lib/features/ledger/data` maps typed records and serializes transactional ledger changes.
- `lib/features/ledger/application` exposes the committed ledger through Riverpod.
- `lib/features/ledger/presentation` contains purchase/sale forms, history and transaction details.
- `lib/features/portfolio/presentation` renders shared Home and Portfolio summaries.
- `lib/features/prices` contains quote contracts, local quote storage and the disabled provider-refresh path.
- `lib/features/settings` stores local preferences and profile references; `lib/features/security` holds the optional device-authentication UI state.
- `lib/app` contains the guarded router, four-destination shell and app theme. Settings is a separate pushed route. Localized resources are in `lib/l10n`.

The ledger is authoritative. Writes are serialized and replay the proposed full history inside a SQLite transaction; invalid changes roll back. Missing prices do not block offline ledger operations. The local SQLite database is not encrypted.

## Privacy, authentication and transfer limits

Ledger entries and profile data are stored locally in app storage. The profile photo is copied into app-private Application Support storage. No portfolio, profile or transaction data is sent to price providers. Provider requests will remain disabled until their individual approval gates pass.

The privacy setting masks values in the UI. Optional device authentication is an app access gate; it does not encrypt the SQLite database or photos against filesystem access, device compromise or OS-level access. Native cold-start/resume, app-switcher cover and credential-fallback checks remain release gates. Do not describe the local database as encrypted.

Encrypted portable backup and restore, atomic recovery, native storage exclusions and device-transfer behavior are still subject to their checklist and platform verification. OS-managed backups depend on device and OS settings. Do not promise Apple migration, Smart Switch, or cross-device restoration until the relevant routes have been tested. No account or mandatory cloud sync is provided.

## Application identifiers

These scaffold identifiers are provisional and must be replaced with approved identifiers before release:

- Android namespace/application ID: `com.example.gold_tracker`
- iOS bundle ID: `com.example.goldTracker`

See [TASKS.md](TASKS.md) and [docs/RELEASE_CHECKLIST.md](docs/RELEASE_CHECKLIST.md) for implementation status and release evidence requirements.
