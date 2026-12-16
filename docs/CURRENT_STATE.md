# Current state

Updated 2026-12-16 (Cairo time, evening redesign pass). `TASKS.md` is the status authority.

## Implementation status

The offline ledger, profile/preferences, quote contract/storage/refresh, analytics, and backup envelope/restore validation are implemented. The trade pages and summary pages are present. Settings now opens as a standalone pushed route from a gear in each root AppBar; bottom navigation has four equal-width destinations (Home, Portfolio, Transactions, Analytics), with icon-only presentation at narrow widths or large text. New tests cover gear navigation/back retention, fixed destination widths, and trade persistence/edit interactions; final rerun is pending because a concurrent Android `flutter run` held the native-assets DLL during this pass.

Daleelak is enabled as the approved primary provider and Qintar as the approved fallback, with source evidence and limitations recorded in `docs/PRICE_EVIDENCE.md`. Daleelak requests have a five-minute minimum; Qintar is limited to one successful request per hour and a 15-minute minimum after failure. Production requests contain no personal or holdings data.

## Verification evidence

- Before the latest shell/settings changes, the host gates passed: format on 80 files with 0 changes, `flutter analyze --no-pub` with no issues, `flutter test --no-pub --reporter expanded` with 94 passing, and `git diff --check` with exit 0 (CRLF warnings only). These gates must be rerun against the current navigation update.
- Latest focused evidence: `dart format` (12 files, 0 changes), `flutter analyze --no-pub` (no issues), price tests (22 passed), app and analytics-page tests (14 passed), and the Home liquidation-summary test (1 passed). The combined wider run exposed the still-open purchase double-tap UI failure in T25 and was stopped while a subsequent trade presentation test stalled; no full-suite pass is claimed.
- Earlier focused evidence: offline journey host test passed on isolated SQLite; analytics (8), persistence (11) and backup (19) tests were reported passing by their owners.
- Android debug APK rebuilt successfully after the live-provider change. The T31 isolated two-process relaunch retest remains pending; it uses `journey-v2.db` and preserves the older probe file. No iOS build/device evidence exists.
- Device operator reported that `flutter install` printed “Uninstalling old version...” while restoring the ordinary debug APK, and the isolated probe directory was absent afterward. The operator stopped device work; do not treat any prior device state as persistence evidence.

## Open gates

- T25–T31 closed 2026-12-16: presentation persistence suite green (double-tap single commit with exact reopen total, sale preview 10 g/+4,500 EGP, delete-cancel + stable-id edit, missing-ID redirect, portfolio without quotes), full host suite 110 passed, 11 on-device ledger cases passed, and the two-process restart probe logged `GOLD_T31_RELAUNCH_OK`/`VERIFY_OK`.
- T38–T39 closed 2026-12-16: injected-batch comparison test (Prices rows vs Home valuation from the same observation) plus feed/refresh/repository failure, stale, cache and disabled-source suites green.
- T44–T47: native config inspected (Android `USE_BIOMETRIC`; iOS Face ID/camera/photo strings in en/ar). Host controller/gate evidence complete in `lock_test.dart` (challenge-before-change, cancel-no-persist, first-frame cover, background/resume serialization). Physical prompt exercise is pending: the SM A576B was not visible to adb at last check. T45/T46/T51/T53 stay unchecked per dependency order until the device session.
- T49–T50 closed 2026-12-16 on host evidence (decrypt-and-compare export with temp cleanup; bounded import validation incl. duplicate keys, revision-bound preview, oversell rejection). T51 host evidence is complete (cancel preserves, revision-change rejection, atomic replacement with rollback and photo staging) but held behind T46. T52 (device restore/corruption/low-space) and T54 (device transfer both ways) remain open.
- T55–T59: host regression recorded at 110 passed. Accessibility matrix host suite passes; TalkBack/VoiceOver walk, Android on-device exercise of the redesigned build, unsigned iOS build on macOS (no Mac available), and release review remain. T60 README must be reconciled after the redesign. No release readiness claim.

## Toolchain and identifiers

Recorded host toolchain: Flutter stable 3.47.7 and Dart 3.13.5. Android debug build used SDK 36, Gradle 9.3.1, AGP 9.1.0, Kotlin 2.4.0 and JDK 25. Android application ID `com.example.gold_tracker` and iOS bundle ID `com.example.goldTracker` are provisional.
