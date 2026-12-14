# Implementation log

## Starting state
Specifications only; Flutter application not yet created by this bundle. Candidate price APIs are unverified. No live API test, platform build, or device migration test has been performed here.

## Provisional decisions
- Weighted average cost, integer piastres/milligrams, Material 3 navigation, replace-on-import backup semantics, price polling and freshness defaults as specified. Review against actual provider and platform capabilities.

## Record during implementation
- Date / task / decision or blocker / evidence (commands and results).

## 2026-12-12 — Specification review before T01

Workspace contained planning files only and no Git repository. Flutter cache metadata showed Flutter stable 3.47.7 and Dart 3.13.5. Java 17 and ANDROID_HOME were found. Doctor, dependency resolution, app tests, builds and device checks remain pending.

Initial sandbox GETs failed. Approved PowerShell Invoke-WebRequest GETs to both exact candidate URLs in PRICES.md returned 200. Invoke-RestMethod confirmed all three Daleelak seller tables. Reduced samples in API_CONTRACT.md. Reviewed [Daleelak API](https://getdaleelak.com/en/api) and [Qintar developer information](https://qintar.app/en/ai/). These findings supersede the starting state above.

| Karat | Daleelak highest dealer buy / same dealer sell | Qintar buy / sell |
| ----- | ---------------------------------------------- | ----------------- |
| 24    | GNT 6822.68 / 6890                             | 6789.52 / 6812.52 |
| 21    | BTC 5922.40 / 5984.30                          | 5941.25 / 5961.25 |
| 18    | iSagha 5061.50 / 5104.25                       | 5074 / 5091       |

EGP per gram. Daleelak observed 13:57 UTC, Qintar updated 14:00:30 UTC. Daleelak 21K directions.buy.best.value was 5955 and directions.sell.best.value was 5922.40. Use seller rows for dealer perspective. The feeds broadly agree on scale. They do not establish independent upstream provenance.

Provider gate remains open. Recheck current terms including history storage and backup, compare dealer direction with an independently documented local dealer quote and verify actual response headers. Qintar also needs explicit side and quota confirmation. No production adapter enabled. Continue from T01.

## 2026-12-12 — Planning handoff after interrupted setup

The initial empty-workspace note is historical. Earlier setup initialized local Git and Android and iOS scaffolds, resolved packages, produced bilingual resources and added initial ledger and widget tests. Android com.example.Gold tracker and iOS com.example.goldTracker remain provisional. Earlier doctor output showed Flutter 3.47.7, Dart 3.13.5 and the Android toolchain. No mobile device was connected at that check. Checks were interrupted before a confirmed analysis, test or build outcome. Verify lockfile commit status. Do not infer any completed task from the presence of a file.

This pass concerns Markdown only. The handoff comprises AGENTS, TASKS and 25 documents under docs. Start with [workflow](MODEL_WORKFLOW.md) and the [per-task plan](TASK_DETAILS.md). T01 is the first verification step in a future authorized implementation session. Retain all existing files. No change to provider approval. Remaining external evidence includes independent pricing direction, usage rights, quotas, native lock and recovery behavior, performance, Android device tests and Apple builds on a supported Mac.

## 2026-12-12 — Batch A, T01–T05

- **T01 pass:** Windows 11 26H2; Flutter stable 3.47.7 / Dart 3.13.5; Android SDK 36.0.0, licenses accepted, JDK 25.0.3. `flutter doctor -v` recognizes Android; Visual Studio is absent. `flutter devices` lists Windows, Chrome and Edge only: no Android device/emulator. iOS build/device checks unavailable on Windows. Initial Git branch `master` had no commits and all project files were untracked. The installed JDK differs from the Java 17 recorded in DEPENDENCIES; verify Gradle compatibility before Android builds.
- **T02 pass:** Existing Android and iOS scaffold, docs and tests were present; nothing was regenerated. Android namespace/application ID `com.example.Gold tracker`; iOS bundle ID `com.example.goldTracker`. Both are provisional. Added ignores for machine-local Android/iOS Flutter config.
- **T03 pass:** `flutter pub get --enforce-lockfile` resolved the pinned dependencies. Staged paths were inspected; `android/local.properties` was excluded. Local root commit `381e819` contains the scaffold, docs and `pubspec.lock`; no push. Eleven newer transitive versions remain outside current constraints, as expected.
- **T04 pass:** `flutter gen-l10n` used `l10n.yaml`; `flutter test test/widget_test.dart` passed English and Arabic title/direction checks (2 tests).
- **T05 pass:** `dart format lib test` formatted 9 files with no changes. Initial analysis found one curly-brace info diagnostic in `lib/core/decimal.dart`; fixed it, then `flutter analyze` reported no issues. Full `flutter test` passed 8 tests. `git diff --check` clean; only the targeted decimal lint fix remains uncommitted.
- **Next:** T06 (GPT-6.3 Astra, very high effort). Android device coverage, Apple tooling/device coverage and the separate future build gates remain outstanding. No build was required for Batch A.

## 2026-12-12 — Ledger slice, T06–T12

- T06–T08 passed. Reused `lib/core/decimal.dart` and verified exact localized parsing, bounds, canonical total entry and half-up per-gram totals. Made the trade type final and shared its UTC time/ID comparison. The user authorized the T07 model assignment override.
- T09–T11 passed. Preserved per-karat weighted-average replay, verified accounting identities and liquidation, and added displayed average cost, per-karat valuation and aggregate overflow checks in `lib/features/ledger/domain/replay.dart`.
- T12 passed. Insert, edit and removal previews replay the proposed order through the final trade, identify the first overselling ID and expose the candidate sale delta separately from the projected positions. An insertion accepts an assigned ID or uses one above the current maximum for ordering. Revisions and durable writes remain repository work.
- Evidence on Windows with Flutter stable 3.47.7 and Dart 3.13.5. Baseline `flutter test` passed 8. Final `dart format lib test` succeeded, `flutter analyze` reported no issues and `flutter test --reporter expanded` passed all 20 (18 financial, 2 widget). Tests in `test/core/decimal_test.dart` and `test/features/ledger/domain/replay_test.dart` cover acceptance examples 1–5 and pure Dart edge cases. No mobile target is connected and there is no `integration_test` directory. Windows cannot run the iOS build. Database rollback and concurrent commits remain future persistence checks.
- `flutter build apk --debug` exited 1 configuring `:android_file_picker`. The configured local Maven mirror contains POMs but lacks `error_prone_annotations-2.18.0.jar` and `j2objc-annotations-2.8.jar`. Gradle launched on Android Studio's Java 25. This platform build failure leaves the pure Dart checks valid. Final format no-change check and `git diff --check` passed.
- Next is T13 (GPT-6.2 Sol, high effort), when authorized.

## 2026-12-12 — Persistence slice, T13–T17

- T13 has host evidence. `lib/core/database.dart` and `lib/core/migrations.dart` create schema v1 transactionally, enable foreign keys on every open and reject unsupported version changes without deleting the file. Host tests reopened v1 and verified that a rejected downgrade preserved the rows and schema version.
- T14 and T15 passed. The typed trade codec preserves UTC milliseconds, input mode, notes and audit metadata and checks the canonical total. The repository serializes reads and writes, checks the expected revision, replays the complete proposed ledger and invalidates affected snapshots inside the same transaction. Only successful commits advance the process-local revision. Quote-based snapshot rebuilding belongs to T40–T41.
- T16 has host evidence. The SQLite tests compared all stored rows and the sequence after reopening following an invalid edit, an invalid deletion and a trigger-injected write failure during snapshot invalidation. `integration_test/ledger_test.dart` registers the same cases with the native sqflite factory.
- T17 has host evidence. A new Riverpod container and database connection reloaded committed history and costs. A failed write preserved the displayed state. The startup widget test verified the localized retry action and a separate SQLite test verified a successful retry after a failed open.
- Android verification. The missing Maven Central POM/JAR pairs were supplied through a temporary Gradle user home for one build, with global settings and the shared Maven mirror unchanged. `flutter build apk --debug` moved past the missing artifacts and exited 1 compiling the existing `android_file_picker` Kotlin Gradle script because `LibraryExtension` could not be resolved. No APK was produced. The SDK reported no emulator or connected Android device. Windows has no iOS build toolchain. Mobile checks keep T13, T16 and T17 open.
- Host tests use the dev-only `sqflite_common_ffi` adapter against temporary SQLite files. On Windows with Flutter 3.47.7 and Dart 3.13.5, `flutter pub get --enforce-lockfile` and formatting passed, `flutter analyze --no-pub` reported no issues, and `flutter test --no-pub --reporter expanded` passed all 32 tests (20 baseline, 11 SQLite persistence cases, and 1 startup widget case). `git diff --check` passed. Local commit `509ef23` includes only the test dependency manifest and lockfile.
- Next is T13 mobile verification, then T16 and T17 (GPT-6.2 Sol, high effort). T18 (GPT-6 Luna, medium effort) follows the persistence gate.

## 2026-12-12 — Android build recovery and mobile verification

- `android_file_picker` 2.4.0 declared AGP 8.5.2 and Kotlin 1.8.22 on its own script classpath. `android/settings.gradle.kts` aligns that classpath with the app's AGP 9.1.0 and Kotlin 2.4.0. This cleared the unresolved `LibraryExtension` and avoided the two missing JARs from the older dependency graph. The existing Gradle init script still uses its local Maven mirror. Global settings, the shared mirror and cached plugin sources were left intact.
- Kotlin then reported different filesystem roots for plugin sources on C: and the project on D:. The Gradle fix disables incremental Kotlin compilation only for subprojects on a different filesystem root. Both picker modules compiled with this setting.
- Toolchain used Gradle 9.3.1, AGP 9.1.0, Kotlin 2.4.0, Android SDK 36 and Android Studio's JDK 25.0.3. App Java and Kotlin targets are 17. The root toolchain versions remain as supplied by the scaffold. [AGP compatibility](https://developer.android.com/build/releases/agp-9-1-0-release-notes), [Kotlin plugin compatibility](https://kotlinlang.org/docs/gradle-configure-project.html), [Gradle Java compatibility](https://docs.gradle.org/current/userguide/compatibility.html).
- Formatting check passed, `flutter analyze --no-pub` reported no issues, and `flutter test --no-pub --reporter expanded` passed all 32 host tests.
- `adb devices -l`, `flutter devices` and `flutter emulators` found no Android target. Temporary emulator provisioning did not produce a runnable emulator because archive downloads timed out. This Windows host has no iOS build toolchain. T13, T16 and T17 remain unchecked pending mobile migration, rollback and app-process relaunch evidence.

## 2026-12-12 — Package identifier correction

- Corrected the package name to `gold_tracker`, updated Dart package imports, and aligned the provisional Android namespace/application ID with the existing Kotlin package as `com.example.gold_tracker`. Updated the scaffold command in FILE_STRUCTURE.md to use a valid Dart project identifier. The iOS bundle ID remains provisional.
- `flutter pub get --no-example` passed. `dart format lib test` completed with 0 files changed; `flutter analyze` reported no issues; `flutter test --reporter expanded` passed all 32 tests. `git diff --check` passed. No Android/iOS build was run.
- No dependency constraints changed. Continue with T13 mobile verification when a supported device is available.

## 2026-12-12 — Android Kotlin package fix

- Corrected `MainActivity.kt` to declare `com.example.gold_tracker`, matching the Android namespace and Kotlin source path. The invalid `com.example.Gold tracker` declaration caused the compiler syntax errors at line 1.
- `flutter build apk --debug --no-pub` succeeded. `flutter devices` detected SM A576B (`RKGL500DDPN`, Android 17 / API 37). The Gradle native-access warning was non-fatal. The app was not launched on-device in this verification.
- Mobile persistence integration and relaunch checks remain open for T13, T16 and T17.

## 2026-12-12 — Android verification recheck

- Rebuilt with `flutter build apk --debug` from the current workspace. Gradle completed in 29.0 seconds and produced `build/app/outputs/flutter-apk/app-debug.apk`. The project-level Gradle fix is recorded in local commit `47e857b`.
- Formatting check and `git diff --check` passed. `flutter analyze --no-pub` reported no issues and `flutter test --no-pub --reporter expanded` passed all 32 host tests.
- Device checks still found no connected Android target or configured emulator. T13, T16 and T17 remain open for native migration, rollback and app-process relaunch evidence.

## 2026-12-12 — Launcher logo

- Used the GT monogram from `assets/logo.jpeg` to create a square `assets/launcher_icon.png`, then regenerated Android mipmap and iOS AppIcon assets. The original logo file is unchanged. No runtime dependency was added.
- `flutter pub get --no-example` passed, `dart format lib test` completed with 0 files changed, `flutter analyze --no-pub` reported no issues, `flutter test --no-pub --reporter expanded` passed all 32 tests, and `flutter build apk --debug --no-pub` succeeded. `git diff --check` passed.
- Android install verification was blocked because `RKGL500DDPN` disconnected and no Android target remained visible to `flutter devices`. iOS compilation is unavailable on Windows.

## 2026-12-12 — Shell, preferences and onboarding (T18–T20)

- **T18 pass:** Added guarded GoRouter startup, safe deep-link return routing, a five-branch indexed shell, responsive scrollable destinations at narrow/large text sizes, and child transaction detail back navigation. Pending settings/ledger states remain behind startup; errors show retry. Deep-link query/private parameters are not forwarded.
- **T19 pass:** Added typed preferences over the existing SQLite `settings` table. Supported device locale is the default, otherwise English; locale changes apply immediately. System/light/dark themes apply immediately and persist independently. Added Arabic/English controls and localized labels.
- **T20 pass:** Added two resumable onboarding steps for language/storage and optional profile name. Step, name and completion persist; continue and skip reach the safe requested tab. Photo selection remains T21. Widget tests simulate process recreation; repository and controller tests reopen SQLite and verify retained values.
- **Verification:** `dart format lib test` formatted 31 files with 0 changes. `flutter analyze` reported no issues. `flutter test --reporter expanded` passed 41 tests. `flutter build apk --debug` succeeded and produced `build/app/outputs/flutter-apk/app-debug.apk`; Gradle emitted a non-fatal JDK native-access warning. `flutter devices` found Windows/Chrome/Edge only and `flutter emulators` found no emulator; mobile integration tests were not run.
- T13, T16 and T17 remain unchecked: migration, rollback and relaunch still need mobile evidence. They were not changed or marked complete here. T21 is next for implementation (GPT-6.2 Sol, high effort); no T21 work was started.

## 2026-12-12 — Android persistence integration recheck

- Device reconnected: SM A576B, Android 17 / API 37, Flutter device ID `RKGL500DDPN`.
- `flutter test integration_test/ledger_test.dart -d RKGL500DDPN --reporter expanded` passed all 11 native integration cases. This verifies schema v1 creation, foreign keys after reopen, downgrade refusal/preservation (T13), plus edit/delete/write-failure rollback after reopen (T16). The provider case commits a trade, disposes its first container, reopens SQLite, and confirms a new container reloads history and totals.
- T13 and T16 are now checked. T17 remains unchecked because this suite recreated providers/reopened the database but did not terminate and relaunch the application process on device. No source changes were needed for this recheck; T18–T20 remain complete and T21 remains untouched.

## 2026-12-12 — Profile privacy and accessibility (T22–T23)

- **T22 pass:** Added persisted `hide_balances` preference without changing locale/theme storage. Settings provides the privacy toggle; profile edits the optional name and uses the existing private photo picker/store actions. Added shared `AmountText`, which masks personal values and their semantics until settings load and supports explicit show/hide.
- **T23 pass:** Added widget coverage for English LTR/Arabic RTL, light/dark/system themes, 320/600 logical pixel widths and 200% text scaling across settings/profile. The compact navigation scrolls horizontally when needed. Set the specified light/dark accent foreground pairs and asserted 4.5:1 contrast for primary and surface text.
- **Verification:** `dart format lib test` completed; `flutter analyze` reported no issues; `flutter test --reporter expanded` passed 48 tests. Focused profile/privacy/repository and 12-case responsive matrix tests passed. Integration APK `assembleDebug` and install succeeded on SM A576B (Android 17); integration launch failed to start Dart Development Service. DDS-disabled retry was stopped to yield the phone/build directory for concurrent T17/T21 verification. No final integration result is claimed.
- T21 remains unchecked: photo picker/store code exists, but no verified device lifecycle evidence is recorded here. T17 remains unchecked. T22 and T23 are checked; no T24 work started.

## 2026-12-12 — Profile photo (T21)

- Onboarding and Profile share optional camera, gallery and remove controls with localized failure messages. The Android system picker needs no new storage permission. iOS camera and photo usage descriptions are bundled in English and Arabic. [Image picker platform setup](https://pub.dev/packages/image_picker/versions/1.2.4).
- Photos use app-private Application Support storage. Intake accepts JPEG and PNG, caps the copy at 5 MiB, checks the 12-megapixel limit before frame decoding, and flushes a fresh private copy before committing a relative filename. The old copy stays available until commit. Failed writes preserve the committed selection. Startup recovers interrupted Android picker results and cleans managed orphans after a successful preferences read.
- Formatting and `flutter analyze --no-pub` passed. `flutter test --no-pub --reporter expanded` passed all 48 host tests, including five photo cases for copy/reopen/replacement/removal, cancellation/denial, validation, failed writes, and orphan cleanup. `flutter build apk --debug --no-pub` produced the normal Android APK.

## 2026-12-12 — Android process relaunch (T17 and T21)

- `flutter test` lost its VM-service WebSocket during the seed launch. The retry with DDS disabled stalled before the test body. Built `integration_test/mobile_process_probe.dart` as an isolated Android debug entrypoint and launched the same installed APK twice via ADB on the Android 17 phone. `am force-stop` left no app PID between launches. A different PID reported a cold launch and passed both checks.
- T17 passed. The second process restored the seeded trade and validated weight, cost and unavailable valuation through Riverpod. T21 passed. It restored the private photo after the synthetic picker temp file was deleted, replaced it, then removed the reference and file. Cancellation and permission denial used injected picker responses. SQLite and Application Support storage ran natively.
- An alternate probe startup did not reach its seed marker before timeout. The repository retains the startup used for the passing run. The normal debug APK was restored to the build output and reinstalled.
- Live camera and gallery interactions and iOS compilation remain unverified. T22 and later were outside this authorization.

## 2026-12-14 — Trade UI, provider/analytics/backup evidence and navigation update

- **Trade UI coverage in progress (T25–T30):** T24 passes its focused mode-clear and first-error-focus test. Existing presentation and app tests cover history sort/filter, empty filters, missing detail IDs, privacy-aware summaries, empty and fully sold portfolios, and retained realized losses. Added SQLite-backed widget cases for double-tap purchase/reopen, historical sale preview, delete cancellation and stable-ID karat edit. A focused run passed navigation (3), preferences (2), responsive matrix (1), history presentation and form mode/error-focus tests; the initial sale-preview assertion did not account for bidi isolates, and that assertion now compares the localized mass string. The real-DB widget harness also uses a bounded pump-until-ready helper. Current full test rerun still awaits the concurrent Android run process to release Flutter's native-assets DLL.
- **T31:** Host offline journey passed with a temporary SQLite file, purchase, correction preserving ID/creation time, second purchase, partial sale, close/reopen, exact cost/gain and unavailable quote. The Android verifier's enum comparison was corrected to compare `kind.name`; the new probe database filename is `journey-v2.db`, leaving the prior file intact. Android two-process final retest is still pending; no device pass is claimed.
- **Provider/price work:** T32 dated source-gate results are in `docs/PRICE_EVIDENCE.md`; reachability is not treated as permission. `approvedSources` remains empty. T33 parser/normalized contract and test-only samples are implemented. T36–T37 storage/refresh behavior is implemented and worker-reported pricing suites pass (16 tests). Daleelak direction comparison is partial, Qintar direction/quota unknown, and intended display/retention rights for both sources remain unresolved.
- **Analytics:** T40–T43 timeline, transactional snapshot rebuild/invalidation, chart/list and gap/privacy coverage are implemented. The analytics owner reports 8 focused tests passing. T38–T39 remain blocked by their task dependencies and source approval/refresh-state gates where applicable.
- **Backup:** T48 envelope codec and deterministic independent vector are implemented; T49 still lacks complete saved-export/chooser-cancel field round-trip evidence, so T50 remains open by dependency. The backup owner reports 19 focused tests passing, including encrypted export cleanup, import cancellation, stale-revision rejection, confirmed replacement, rollback, photo recovery and envelope tampering. Do not infer portable transfer completion from host tests.
- **Host gates:** The last full host run before this navigation update passed `dart format lib test integration_test` (80 files, 0 changes), `flutter analyze --no-pub` (no issues), `flutter test --no-pub --reporter expanded` (94 passed), and `git diff --check` (exit 0, CRLF warnings only). Re-run these gates on the latest shell and tests. Android debug build success is separately reported; no iOS build evidence.
- **Navigation revision:** Replaced the five-branch shell with four equal-width bottom destinations (Home, Portfolio, Transactions, Analytics). A localized gear opens standalone `/settings`; the privacy action remains beside it in every shell AppBar. Settings now has its own AppBar/back route; profile and backup remain nested from settings. Updated navigation and responsive tests, but final current-revision test results are pending. README and CURRENT_STATE now describe this shape.
- **Review/status:** T59 review found no new broad permissions, credentials, or private-data logging in reviewed app sources. Android manifest includes only the existing biometric/internet declarations and text-processing query; database remains plaintext by design, and device lock/transfer gates remain open. Both app identifiers remain provisional. T25–T31, T34–T35, T38–T39, T44–T47 and T49–T59 remain open until their own gates and dependencies have evidence. T24, T32–T33, T36–T37, T40–T43, T48 and T60 are checked in TASKS with the worker evidence listed above.
- **Device-data incident:** During attempted restoration of the normal debug APK, `flutter install` printed “Uninstalling old version...”; the isolated probe directory was then absent. The device operator treated this as app-data removal and stopped further device work. This does not establish a successful T31 run; any prior on-device ledger state may have been erased. Do not use that device result as persistence evidence.

## 2026-12-14 — Price-feed debug diagnostics

- Added debug-console events for disabled providers, HTTP status/timing/content type, bounded response size, normalized price rows, selected view state, and stable failure categories. Raw response bodies, validators, exception text, profile data and holdings are not logged. Debug output is disabled in release builds.
- Price diagnostics are covered by the focused suite. `flutter analyze --no-pub` passed with no issues; the final focused price suite passed 22 tests.

## 2026-12-14 — Enabling approved price providers

- Current public GET probes returned HTTP 200 for Daleelak (23:58 UTC) and Qintar (same Cairo date). Current docs and live `iSagha` values verified EGP/g units, all three karats, side direction, attribution terms and source cadence. Evidence and sanitized observations are in `docs/PRICE_EVIDENCE.md`; no credentials, personal data or holdings were sent.
- Enabled Daleelak as primary and Qintar as fallback. Daleelak allows commercial use with visible attribution and documents request limits; Qintar's numeric quota is unpublished, so successful refreshes are throttled to one hour and failed retries to at least 15 minutes. Daleelak's current quote observation is over two hours old and is therefore displayed as stale until refreshed.
- Deterministic tests do not contact providers: app test harnesses override the repository with an empty allow-list. Verification: format on 12 files (0 changes), analyze (no issues), prices (22 passed), app/analytics-page (14 passed), and Home liquidation summary (1 passed). Android build is pending for this revision.
- `flutter build apk --debug` succeeded (88.5 seconds). Gradle emitted Java native-access and SDK XML-version warnings, but the APK was produced. The wider combined run still has an open T25 purchase-form test failure and stalled trade presentation test; this does not change the price-suite result. T38–T39 and full regression remain open.
