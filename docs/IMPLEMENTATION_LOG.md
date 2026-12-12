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
