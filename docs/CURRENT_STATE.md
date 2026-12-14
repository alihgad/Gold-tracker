# Current state

Updated 2026-12-14 (Cairo time). `TASKS.md` is the status authority.

## Implementation status

The offline ledger, profile/preferences, quote contract/storage/refresh, analytics, and backup envelope/restore validation are implemented. The trade pages and summary pages are present. Settings now opens as a standalone pushed route from a gear in each root AppBar; bottom navigation has four equal-width destinations (Home, Portfolio, Transactions, Analytics), with icon-only presentation at narrow widths or large text. New tests cover gear navigation/back retention, fixed destination widths, and trade persistence/edit interactions; final rerun is pending because a concurrent Android `flutter run` held the native-assets DLL during this pass.

Daleelak is enabled as the approved primary provider and Qintar as the approved fallback, with source evidence and limitations recorded in `docs/PRICE_EVIDENCE.md`. Daleelak requests have a five-minute minimum; Qintar is limited to one successful request per hour and a 15-minute minimum after failure. Production requests contain no personal or holdings data.

## Verification evidence

- Before the latest shell/settings changes, the host gates passed: format on 80 files with 0 changes, `flutter analyze --no-pub` with no issues, `flutter test --no-pub --reporter expanded` with 94 passing, and `git diff --check` with exit 0 (CRLF warnings only). These gates must be rerun against the current navigation update.
- Latest focused evidence: `dart format` (12 files, 0 changes), `flutter analyze --no-pub` (no issues), price tests (22 passed), app and analytics-page tests (14 passed), and the Home liquidation-summary test (1 passed). The combined wider run exposed the still-open purchase double-tap UI failure in T25 and was stopped while a subsequent trade presentation test stalled; no full-suite pass is claimed.
- Earlier focused evidence: offline journey host test passed on isolated SQLite; analytics (8), persistence (11) and backup (19) tests were reported passing by their owners.
- Android debug APK build succeeded in the prior revision. Rebuild after the live-provider change. The T31 isolated two-process relaunch retest remains pending; it uses `journey-v2.db` and preserves the older probe file. No iOS build/device evidence exists.
- Device operator reported that `flutter install` printed “Uninstalling old version...” while restoring the ordinary debug APK, and the isolated probe directory was absent afterward. The operator stopped device work; do not treat any prior device state as persistence evidence.

## Open gates

- T25–T30: finish the newly added trade UI persistence, preview, delete-cancel, and edit tests, then close only the individually evidenced IDs. T24 passed mode-clear and first-error focus coverage.
- T31: Android process restart probe; host journey alone is insufficient.
- T38–T39: complete valuation/attribution integration checks and failure/cache coverage for enabled providers.
- T44–T47: native authentication prompt, lifecycle cover, and physical-device scenarios.
- T49–T54: complete export/restore, atomic recovery, platform transfer exclusions, and device transfer checks.
- T55–T59: full regression after current navigation change, full accessibility walk, Android/iOS evidence, and release review. T60 README is complete and should be reconciled again after further evidence. No release readiness claim.

## Toolchain and identifiers

Recorded host toolchain: Flutter stable 3.47.7 and Dart 3.13.5. Android debug build used SDK 36, Gradle 9.3.1, AGP 9.1.0, Kotlin 2.4.0 and JDK 25. Android application ID `com.example.gold_tracker` and iOS bundle ID `com.example.goldTracker` are provisional.
