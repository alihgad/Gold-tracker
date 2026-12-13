# Current state

## Project state

Partial offline-first Flutter app with Android/iOS scaffolds, ledger, SQLite persistence, bilingual shell, profile/settings and privacy masking. T01–T23 are checked complete, including the newly verified T17 and T21.

## Latest verification

- Flutter stable 3.47.7 / Dart 3.13.5. `dart format lib test` passed; `flutter analyze` reported no issues; full host `flutter test --reporter expanded` passed 48. Focused privacy/profile/repository tests and the 12-case responsive matrix passed. `git diff --check` passed.
- Android debug APK built successfully. On an Android 17 phone, an isolated test APK cold-launched in a new process after a verified force-stop. It restored ledger history and totals, found the private photo after deletion of the picker temp file, and verified replacement and removal. Photo selection, cancellation and denial used injected picker responses.
- The earlier 11 native ledger cases verified schema, foreign keys, downgrade preservation and rollback after reopening.
- No iOS build/device evidence. No release claim.

## Next task and model

T24 is the next unchecked task, assigned to GPT-6.2 Sol at high effort. It requires separate authorization.

## Relevant references

Use AGENTS.md, TOKEN_POLICY.md, MODEL_WORKFLOW.md and MODEL_ASSIGNMENTS.md for the next authorized task. The Android process probe is in `integration_test/mobile_process_probe.dart`. T22/T23 evidence remains in the implementation log and focused tests.

## Blockers

Flutter test's Android VM-service connection was unreliable. The standalone process probe passed without that transport. Live camera and gallery interactions remain unverified. No macOS/Xcode/iOS target. Provider approval remains unresolved.

## Next session

Resume from the latest implementation log and actual worktree. The latest authorized work stopped at T21. Do not start T24 without authorization.
