# Current state

Updated 2026-12-14 (Cairo time). `TASKS.md` is the status authority.

## Implementation status

The offline ledger, profile/preferences, quote contract/storage/refresh, analytics, and backup envelope/restore validation are implemented. The trade pages and summary pages are present. Settings now opens as a standalone pushed route from a gear in each root AppBar; bottom navigation has four equal-width destinations (Home, Portfolio, Transactions, Analytics), with icon-only presentation at narrow widths or large text. New tests cover gear navigation/back retention, fixed destination widths, and trade persistence/edit interactions; final rerun is pending because a concurrent Android `flutter run` held the native-assets DLL during this pass.

Provider adapters remain disabled: `approvedSources` is empty. `docs/PRICE_EVIDENCE.md` records dated reachability and partial-contract evidence, with dealer direction, live quota behavior, and data-use rights still unresolved. No production requests are made without a fully approved source.

## Verification evidence

- Before the latest shell/settings changes, the host gates passed: format on 80 files with 0 changes, `flutter analyze --no-pub` with no issues, `flutter test --no-pub --reporter expanded` with 94 passing, and `git diff --check` with exit 0 (CRLF warnings only). These gates must be rerun against the current navigation update.
- The latest focused run passed navigation (3 tests), preferences (2 tests), responsive accessibility (1 matrix test), and the first two ledger presentation tests. It then found a mismatched expected display string in the new historical sale preview test; a subsequent run was blocked by the simultaneous Android run. The new purchase double-tap/reopen and karat-edit/delete-cancel cases have not yet completed.
- Earlier focused evidence: six ledger presentation tests and ten app tests passed; offline journey host test passed on isolated SQLite; pricing (16, later 19), analytics (8), persistence (11) and backup (19) tests were reported passing by their owners.
- Android debug APK build succeeded. The T31 isolated two-process relaunch retest remains pending; it uses `journey-v2.db` and preserves the older probe file. No iOS build/device evidence exists.
- Device operator reported that `flutter install` printed “Uninstalling old version...” while restoring the ordinary debug APK, and the isolated probe directory was absent afterward. The operator stopped device work; do not treat any prior device state as persistence evidence.

## Open gates

- T25–T30: finish the newly added trade UI persistence, preview, delete-cancel, and edit tests, then close only the individually evidenced IDs. T24 passed mode-clear and first-error focus coverage.
- T31: Android process restart probe; host journey alone is insufficient.
- T34–T35: primary/fallback provider approval and live behavior; keep disabled.
- T44–T47: native authentication prompt, lifecycle cover, and physical-device scenarios.
- T49–T54: complete export/restore, atomic recovery, platform transfer exclusions, and device transfer checks.
- T55–T59: full regression after current navigation change, full accessibility walk, Android/iOS evidence, and release review. T60 README is complete and should be reconciled again after further evidence. No release readiness claim.

## Toolchain and identifiers

Recorded host toolchain: Flutter stable 3.47.7 and Dart 3.13.5. Android debug build used SDK 36, Gradle 9.3.1, AGP 9.1.0, Kotlin 2.4.0 and JDK 25. Android application ID `com.example.gold_tracker` and iOS bundle ID `com.example.goldTracker` are provisional.
