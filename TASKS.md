# Implementation checklist

Use [individual task instructions](docs/TASK_DETAILS.md) and [workflow](docs/MODEL_WORKFLOW.md). Follow [execution and recovery](docs/IMPLEMENTATION_PHASES.md) and [model batches](docs/MODEL_ASSIGNMENTS.md). Check IDs only with evidence. Record blocked IDs in the log and continue independent steps. For resume discipline consult [CURRENT_STATE](docs/CURRENT_STATE.md) and [TOKEN_POLICY](docs/TOKEN_POLICY.md); this checklist remains the sole status authority.

## 1. Bootstrap

Read [FILE_STRUCTURE](docs/FILE_STRUCTURE.md) and [test plan](docs/TEST_PLAN.md).

- [x] T01 Inspect git status, Flutter version, doctor -v, devices and Android licenses. Record host blockers.
- [x] T02 Verify Git and both platform scaffolds. Preserve existing files.
- [x] T03 Resolve compatible base packages and commit pubspec.lock locally with scaffold after checking staged paths.
- [x] T04 Verify the bilingual shell, generated translations and smoke tests.
- [x] T05 Configure linting and run baseline checks.

## 2. Ledger

Read [ARCHITECTURE](docs/ARCHITECTURE.md) and [test plan](docs/TEST_PLAN.md).

- [x] T06 Verify or complete exact decimal normalization and bounds.
- [x] T07 Implement immutable trade and position models plus stable sorting.
- [x] T08 Implement both entry modes with half-up rounding.
- [x] T09 Replay purchases and partial sales by karat.
- [x] T10 Add complete liquidation, repurchase and aggregate identities.
- [x] T11 Implement nullable valuation and percentages.
- [x] T12 Validate historical mutations and sale previews with acceptance examples 1–5.

## 3. Persistence

Read [DATABASE](docs/DATABASE.md) and [test plan](docs/TEST_PLAN.md).

- [ ] T13 Create schema v1 and migration test on empty database. Host SQLite verified. Pending migration checks on a mobile target.
- [x] T14 Implement typed row codecs and UTC round trips.
- [x] T15 Implement serialized writes with transactional replay.
- [ ] T16 Test rollback on edit, delete and simulated write failure. Host SQLite verified. Pending rollback checks on a mobile target.
- [ ] T17 Expose committed history and totals through providers and verify relaunch. Host reopen and retry verified. Pending an app process relaunch on a mobile target.

## 4. Shell

Read [UI_DESIGN](docs/UI_DESIGN.md) and [test plan](docs/TEST_PLAN.md).

- [ ] T18 Wire guarded navigation and five tabs.
- [ ] T19 Persist locale and theme with system defaults.
- [ ] T20 Build resumable onboarding and skip path.
- [ ] T21 Implement private photo copy, cancellation and removal.
- [ ] T22 Build profile and settings with persisted privacy toggle.
- [ ] T23 Test Arabic, dark mode and large text.

## 5. Trading

Read [STATE_MANAGEMENT](docs/STATE_MANAGEMENT.md) and [test plan](docs/TEST_PLAN.md).

- [ ] T24 Build shared form and localized field errors.
- [ ] T25 Save purchases with exact preview and duplicate guard.
- [ ] T26 Display available historical weight and sale preview.
- [ ] T27 Save sales and reject invalid future ledger effects.
- [ ] T28 List and filter history with details.
- [ ] T29 Implement stable-id edits and confirmed deletion.
- [ ] T30 Render Portfolio and Home from persisted trades without quotes.
- [ ] T31 Test full offline journey after restart.

## 6. Prices

Read [API_CONTRACT](docs/API_CONTRACT.md) and [test plan](docs/TEST_PLAN.md).

- [ ] T32 Recheck provider gates and record evidence separately for each.
- [ ] T33 Create normalized contract and test-only samples.
- [ ] T34 Implement validated dealer selection for eligible primary.
- [ ] T35 Implement fallback only after its gate passes.
- [ ] T36 Persist coherent batches and test offline selection.
- [ ] T37 Implement coalescing, cooldown, retry and lifecycle handling.
- [ ] T38 Build Prices with attribution and wire valuations.
- [ ] T39 Test failures, stale data and disabled adapters.

## 7. History

Read [DATABASE](docs/DATABASE.md) and [test plan](docs/TEST_PLAN.md).

- [ ] T40 Derive points from quote and trade events.
- [ ] T41 Invalidate and rebuild on historical changes.
- [ ] T42 Build range selection, charts and accessible list.
- [ ] T43 Test gaps, same-time events and privacy.

## 8. Lock

Read [security](docs/SECURITY.md) and [test plan](docs/TEST_PLAN.md).

- [ ] T44 Configure native authentication and usage strings.
- [ ] T45 Implement enrollment check, enable and disable challenges.
- [ ] T46 Cover cold start, task switch and resume before rendering data.
- [ ] T47 Test cancellation, fallback and repeated lifecycle events on devices.

## 9. Portability

Read [BACKUP_FORMAT](docs/BACKUP_FORMAT.md) and [test plan](docs/TEST_PLAN.md).

- [ ] T48 Implement envelope codec and deterministic test vectors.
- [ ] T49 Export consistent encrypted payload via system chooser.
- [ ] T50 Bound and validate import before preview.
- [ ] T51 Implement confirmed atomic replacement and photo recovery.
- [ ] T52 Test corruption, cancellation, low space and recovery.
- [ ] T53 Configure Android extraction and iOS storage rules.
- [ ] T54 Verify restore and transfer on available devices.

## 10. Release checks

Read [ACCEPTANCE](docs/ACCEPTANCE.md) and [test plan](docs/TEST_PLAN.md).

- [ ] T55 Run full automated suite and record counts.
- [ ] T56 Walk both locales and accessibility matrix.
- [ ] T57 Build Android and exercise offline restart on device.
- [ ] T58 Build unsigned iOS on macOS and exercise physical device checks.
- [ ] T59 Review logs, permissions, provider terms and identifiers.
- [ ] T60 Complete README and list all outstanding gates.
