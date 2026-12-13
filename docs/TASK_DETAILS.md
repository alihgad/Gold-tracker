# Task instructions

[Checklist](../TASKS.md) owns status. Each heading names the objective. Prerequisites refer to working contracts. Missing device evidence keeps a task open while independent work proceeds. Read [workflow](MODEL_WORKFLOW.md) for blocked cases. Paths abbreviate lib/features unless rooted at app, shared or core under lib, a platform, tests or a named document. Append .dart to source stems and add matching tests for each change. For every ID the named check and the slice checks are its completion criteria. Record evidence in the log.

## T01 Inspect git status, Flutter version, doctor -v, devices and Android licenses. Record host blockers.

- **Requires** – · **Scope** IMPLEMENTATION_LOG
- Record host, SDK, Git state, licenses and device list.
- **Pass when** Compare doctor output with installed targets. Identify unavailable targets individually.
- **Avoid** assuming a connected browser is a phone.
- **Next** T02

## T02 Verify Git and both platform scaffolds.

- **Requires** T01 · **Scope** android, ios, pubspec.yaml
- Inspect existing scaffold and identifiers before creating anything.
- **Pass when** Both targets and original docs survive. Verify namespace and bundle ID.
- **Avoid** recreating the project over existing files.
- **Next** T03

## T03 Resolve compatible base packages and commit pubspec.lock locally with scaffold after checking staged paths.

- **Requires** T02 · **Scope** pubspec.yaml, pubspec.lock
- Compare resolved versions with DEPENDENCIES and inspect staged files.
- **Pass when** Locked resolution succeeds and local commit includes lockfile without secrets.
- **Avoid** upgrading all packages or pushing.
- **Next** T04

## T04 Verify the bilingual shell and smoke tests.

- **Requires** T03 · **Scope** lib/main.dart, app/app, l10n
- Generate delegates from matching keys and load localized shell.
- **Pass when** Pump en and ar. Verify titles, LTR and RTL after settling.
- **Avoid** hardcoded visible text.
- **Next** T05

## T05 Configure linting and run baseline checks.

- **Requires** T04 · **Scope** analysis_options.yaml, test
- Configure lints and capture baseline.
- **Pass when** Formatting clean, analysis clean and smoke tests green with counts.
- **Avoid** ignoring diagnostics.
- **Next** T06

## T06 Implement exact decimal normalization and bounds.

- **Requires** T05 · **Scope** core/decimal
- Normalize digits and separators before bounded integer parsing.
- **Pass when** Arabic and Persian samples match ASCII. Reject signed, grouped, excess digits and overflow.
- **Avoid** parsing via double.
- **Next** T07

## T07 Implement immutable trade and position models plus stable sorting.

- **Requires** T06 · **Scope** ledger/domain/replay
- Define immutable inputs and stable comparison.
- **Pass when** Shuffled records produce same result. Duplicate ID and 22K rejected.
- **Avoid** using insertion order alone.
- **Next** T08

## T08 Implement both entry modes with half-up rounding.

- **Requires** T07 · **Scope** ledger/domain/replay
- Preserve entered mode and amount.
- **Pass when** 1.125g at 6000.01 yields 675001 piastres. 3g total 100 retains 10000.
- **Avoid** repricing total mode.
- **Next** T09

## T09 Replay purchases and partial sales by karat.

- **Requires** T08 · **Scope** ledger/domain/replay
- Allocate remaining cost independently per karat.
- **Pass when** Acceptance 1 matches every field plus loss case in ACCEPTANCE.
- **Avoid** using average rounded for display.
- **Next** T10

## T10 Add complete liquidation, repurchase and aggregate identities.

- **Requires** T09 · **Scope** ledger/domain/replay
- Zero residual on final sale and preserve lifetime flows.
- **Pass when** Acceptance 2 and repurchase pass. Check S + V − P against R + U.
- **Avoid** resetting realized gains.
- **Next** T11

## T11 Implement nullable valuation and percentages.

- **Requires** T10 · **Scope** ledger/domain/replay
- Calculate per-karat liquidation then total and signed basis points.
- **Pass when** Acceptance 3 gives 663 basis points. Missing held quote suppresses combined result.
- **Avoid** substituting zero.
- **Next** T12

## T12 Validate historical mutations and sale previews with acceptance examples 1–5.

- **Requires** T11 · **Scope** ledger/domain/replay, ledger/application/ledger_controller
- Preview candidate with same ordering as save and validate entire suffix.
- **Pass when** Run ACCEPTANCE 1–5. Backdated change invalidating later sale fails before write.
- **Avoid** checking current balance alone.
- **Next** T13

## T13 Create schema v1 and migration test on empty database.

- **Requires** T05 · **Scope** core/database, core/migrations
- Create schema and enable foreign keys on each open.
- **Pass when** Open twice on target. Invalid foreign key fails. Unsupported downgrade leaves file intact.
- **Avoid** destructive migration.
- **Next** T14

## T14 Implement typed row codecs and UTC round trips.

- **Requires** T07,T13 · **Scope** ledger/data/trade_repository
- Map fields including timestamps, note and original mode.
- **Pass when** Round trip null note, Arabic note, millisecond ties and total input.
- **Avoid** local timestamp strings.
- **Next** T15

## T15 Implement serialized writes with transactional replay.

- **Requires** T12,T14 · **Scope** ledger/data/trade_repository
- Queue candidate mutations, replay, invalidate projections and commit.
- **Pass when** Concurrent sales for last gram yield one success and one rejection.
- **Avoid** publishing optimistic balances.
- **Next** T16

## T16 Test rollback on edit, delete and simulated write failure.

- **Requires** T15 · **Scope** integration_test/ledger_test
- Inject failure before commit and attempt invalid edits and deletes.
- **Pass when** After reopen compare every row and prior revision with baseline.
- **Avoid** checking only visible counts.
- **Next** T17

## T17 Expose committed history and totals through providers and verify relaunch.

- **Requires** T15 · **Scope** ledger/application/ledger_controller
- Expose committed state and retry on failed open.
- **Pass when** Relaunch retains trade and totals. Read failure shows retry.
- **Avoid** mapping errors to empty.
- **Next** T18

## T18 Wire guarded navigation and four tabs with standalone settings.

- **Requires** T17 · **Scope** app/router, app/shell
- Apply startup guards and keep tab state.
- **Pass when** Exercise deep link before onboarding, back from detail and tab return.
- **Avoid** rendering data under pending guard.
- **Next** T19

## T19 Persist locale and theme with system defaults.

- **Requires** T18 · **Scope** settings/application/preferences, app/theme
- Persist language and appearance independently.
- **Pass when** Change locale and theme, restart, verify RTL and system theme reaction.
- **Avoid** restart-only locale switch.
- **Next** T20

## T20 Build resumable onboarding and skip path.

- **Requires** T19 · **Scope** settings/presentation/onboarding
- Persist step and optional inputs.
- **Pass when** Kill at step two then resume. Skip and restart bypass welcome.
- **Avoid** mandatory profile.
- **Next** T21

## T21 Implement private photo copy, cancellation and removal.

- **Requires** T20 · **Scope** settings/data/settings_repository, settings/presentation/profile
- Stage validated private image and update reference atomically.
- **Pass when** Remove picker temp then restart. Denial, cancellation and removal behave correctly.
- **Avoid** saving picker path.
- **Next** T22

## T22 Build profile and settings with persisted privacy toggle.

- **Requires** T21 · **Scope** settings/presentation/settings, shared/amount_text
- Persist masking and expose explicit reveal.
- **Pass when** After restart inspect visible text and semantics for leaks.
- **Avoid** masking only home.
- **Next** T23

## T23 Test Arabic, dark mode and large text.

- **Requires** T22 · **Scope** test/shared, app/theme
- Exercise accessibility matrix.
- **Pass when** Both themes and languages at 320 and 600 with 200% text pass without clipping.
- **Avoid** shrinking user text scale.
- **Next** T24

## T24 Build shared form and localized field errors.

- **Requires** T12,T22 · **Scope** ledger/presentation/trade_form
- Validate localized input on changes and switch mode.
- **Pass when** Changing mode clears amount. Invalid submit focuses first error.
- **Avoid** accepting a hidden stale amount.
- **Next** T25

## T25 Save purchases with exact preview and duplicate guard.

- **Requires** T24 · **Scope** ledger/presentation/trade_form, ledger/application/ledger_controller
- Save purchase with single-flight token.
- **Pass when** Double tap creates one row. Reopen retains exact preview total.
- **Avoid** retrying uncertain writes automatically.
- **Next** T26

## T26 Display available historical weight and sale preview.

- **Requires** T25 · **Scope** ledger/domain/replay, ledger/presentation/trade_form
- Compute quantity immediately before proposed sale.
- **Pass when** Preview acceptance 1 shows 10g available and +4500 EGP. Future purchases excluded.
- **Avoid** using final holdings.
- **Next** T27

## T27 Save sales and reject invalid future ledger effects.

- **Requires** T26 · **Scope** ledger/application/ledger_controller
- Recheck sale against current revision.
- **Pass when** Partial and final sales persist. Later oversell rejected after concurrent change.
- **Avoid** trusting old preview.
- **Next** T28

## T28 List and filter history with details.

- **Requires** T27 · **Scope** ledger/presentation/history, ledger/presentation/trade_detail
- Filter with AND and order descending by instant then ID.
- **Pass when** Test tied timestamps, empty filter and missing detail ID.
- **Avoid** filtering replay inputs.
- **Next** T29

## T29 Implement stable-id edits and confirmed deletion.

- **Requires** T28 · **Scope** ledger/presentation/trade_form, ledger/presentation/trade_detail
- Preserve ID and creation time. Confirm removal.
- **Pass when** Cancel leaves rows. Illegal delete rolls back. Valid karat edit updates both balances.
- **Avoid** delete then reinsert for edit.
- **Next** T30

## T30 Render Portfolio and Home from persisted trades without quotes.

- **Requires** T29 · **Scope** portfolio/presentation/home, portfolio/presentation/portfolio
- Project shared summary with unavailable state.
- **Pass when** Test empty, held without prices, fully sold and realized loss.
- **Avoid** hiding realized values due to missing quotes.
- **Next** T31

## T31 Test full offline journey after restart.

- **Requires** T30 · **Scope** integration_test/ledger_test
- Exercise first launch offline through correction and sale.
- **Pass when** Terminate and restart offline. Match persisted history, cost and gain.
- **Avoid** mocking database in device journey.
- **Next** T32

## T32 Recheck provider gates and record evidence separately for each.

- **Requires** T01 · **Scope** PRICES, IMPLEMENTATION_LOG
- Record provider-specific evidence using approval table.
- **Pass when** For each source record dated pass or blocked evidence per criterion. Keep blocked adapters disabled.
- **Avoid** equating a 200 with approval.
- **Next** T33

## T33 Create normalized contract and test-only samples.

- **Requires** T05 · **Scope** prices/domain/quote_set, test/fixtures
- Define normalized batch and isolated sanitized samples.
- **Pass when** Decode both documented examples and reject duplicate karats, wrong units and invalid tokens.
- **Avoid** bundling samples in app.
- **Next** T34

## T34 Implement validated dealer selection for eligible primary.

- **Requires** T32,T33 · **Scope** prices/data/daleelak
- Require primary approval. Choose highest valid dealer buy with same-row sell.
- **Pass when** 24K sample selects 682268 and 689000. Crossed summary never changes row.
- **Avoid** using directions summary.
- **Next** T35

## T35 Implement fallback only after its gate passes.

- **Requires** T32,T33 · **Scope** prices/data/qintar
- Require fallback approval and verified side mapping.
- **Pass when** Compare all three pairs against documented response. Reject false success and bad timestamps.
- **Avoid** inferring side by relative price.
- **Next** T36

## T36 Persist coherent batches and test offline selection.

- **Requires** T13,T33 · **Scope** prices/data/quote_repository
- Persist changed sets transactionally and rank whole batches.
- **Pass when** Restart offline with fresh, stale, unknown and partial candidates. Assert exact selected set.
- **Avoid** mixing sources.
- **Next** T37

## T37 Implement coalescing, cooldown, retry and lifecycle handling.

- **Requires** T36 · **Scope** prices/application/refresh_controller
- Coalesce refresh and observe source delays.
- **Pass when** Fake clock proves one request on simultaneous triggers, no background poll and no early 429 retry.
- **Avoid** unbounded retries.
- **Next** T38

## T38 Build Prices with attribution and wire valuations.

- **Requires** T30,T37 · **Scope** prices/presentation/prices, portfolio/presentation
- Wire credit, both sides, time and status to selected batch.
- **Pass when** Use injected observations to compare Home and Portfolio. Disabled sources show unavailable.
- **Avoid** presenting fetch time as quote time.
- **Next** T39

## T39 Test failures, stale data and disabled adapters.

- **Requires** T38 · **Scope** test/features/prices
- Run malformed, timeout, 304, cache and disabled-source scenarios.
- **Pass when** Assert no requests to disabled providers and valid cache preserved on each failure.
- **Avoid** reporting fixtures as live checks.
- **Next** T40

## T40 Derive points from quote and trade events.

- **Requires** T15,T36 · **Scope** analytics/domain/timeline
- Merge ordered events through each observation.
- **Pass when** Earlier holdings count. First quote never appears on prior trade.
- **Avoid** interpolation.
- **Next** T41

## T41 Invalidate and rebuild on historical changes.

- **Requires** T40 · **Scope** analytics/domain/timeline, core/database
- Invalidate from earliest affected instant under write queue.
- **Pass when** Compare edited and deleted histories with full replay. Failed write preserves points.
- **Avoid** updating just last point.
- **Next** T42

## T42 Build range selection, charts and accessible list.

- **Requires** T41,T22 · **Scope** analytics/presentation/analytics
- Expose ranges, separate series and equivalent point list.
- **Pass when** Check boundaries and empty range. Accessible totals match projection.
- **Avoid** converting chart doubles back to money.
- **Next** T43

## T43 Test gaps, same-time events and privacy.

- **Requires** T42 · **Scope** test/features/analytics
- Verify expiry gaps, ties and hiding.
- **Pass when** One point per instant. No hidden figures in labels, tooltips or semantics.
- **Avoid** connecting missing points.
- **Next** T44

## T44 Configure native authentication and usage strings.

- **Requires** T18 · **Scope** android/app, ios/Runner
- Configure supported native hosts and localized permission reasons.
- **Pass when** Inspect manifests and plists and exercise prompt on each available platform.
- **Avoid** requesting unrelated permissions.
- **Next** T45

## T45 Implement enrollment check, enable and disable challenges.

- **Requires** T44 · **Scope** security/application/lock_controller
- Challenge before enabling or disabling.
- **Pass when** Cancel leaves prior policy. Unenrolled device offers safe recovery.
- **Avoid** treating errors as successful auth.
- **Next** T46

## T46 Cover cold start, task switch and resume before rendering data.

- **Requires** T45 · **Scope** app/router, shared/privacy_cover
- Cover before first frame and on inactive. Serialize resume.
- **Pass when** Simulate native prompt resume, task switch and deep link. One challenge and no private frame.
- **Avoid** relying solely on blur.
- **Next** T47

## T47 Test cancellation, fallback and repeated lifecycle events on devices.

- **Requires** T46 · **Scope** integration_test/privacy_test
- Exercise physical lock and fallback scenarios.
- **Pass when** Record device, OS, cancellation, credential fallback and switcher observation per target.
- **Avoid** passing from widget tests alone.
- **Next** T48

## T48 Implement envelope codec and deterministic test vectors.

- **Requires** T05 · **Scope** backup/data/envelope
- Implement envelope independently of storage.
- **Pass when** Compare bytes with independently derived vector using fixed test salt and nonce. Real exports differ.
- **Avoid** fixed production randomness.
- **Next** T49

## T49 Export consistent encrypted payload via system chooser.

- **Requires** T17,T21,T36,T48 · **Scope** backup/application/backup_controller, backup/presentation/backup
- Snapshot under queue, encrypt, then hand off.
- **Pass when** Decrypt saved file and compare all portable fields. Cancel leaves no plaintext.
- **Avoid** sharing raw database.
- **Next** T50

## T50 Bound and validate import before preview.

- **Requires** T49 · **Scope** backup/data/restore
- Bound header, authenticate and validate complete payload.
- **Pass when** Reject bad size, wrong count, version, duplicate keys and oversell before preview.
- **Avoid** parsing unauthenticated payload.
- **Next** T51

## T51 Implement confirmed atomic replacement and photo recovery.

- **Requires** T41,T46,T50 · **Scope** backup/data/restore, backup/application/backup_controller
- Bind confirmation to validated payload and revision, stage photo then replace.
- **Pass when** Cancel preserves old state. Success survives restart with destination lock unchanged.
- **Avoid** reopening a changed source file.
- **Next** T52

## T52 Test corruption, cancellation, low space and recovery.

- **Requires** T51 · **Scope** integration_test/restore_test
- Inject corruption, failed writes and interruption.
- **Pass when** Observe complete old or new dataset and readable matching photo at every failure point.
- **Avoid** checking happy path only.
- **Next** T53

## T53 Configure Android extraction and iOS storage rules.

- **Requires** T21,T45 · **Scope** android/app/src/main, ios/Runner
- Define eligible storage and credential exclusions.
- **Pass when** Inspect both Android rule generations and iOS storage and verify no lock secrets in transfer scope.
- **Avoid** including temporary exports.
- **Next** T54

## T54 Verify restore and transfer on available devices.

- **Requires** T52,T53 · **Scope** integration_test/restore_test, IMPLEMENTATION_LOG
- Test portable exchange both ways and available OS transfers.
- **Pass when** Record route, OS and before/after data comparison. Separate unavailable methods.
- **Avoid** promising untested migration.
- **Next** T55

## T55 Run full automated suite and record counts.

- **Requires** T31,T39,T43,T47,T52 · **Scope** test, integration_test, IMPLEMENTATION_LOG
- Run full regression suites and separate unsupported targets.
- **Pass when** Record exact commands, counts, failures, skips and revisions.
- **Avoid** treating skipped tests as passes.
- **Next** T56

## T56 Walk both locales and accessibility matrix.

- **Requires** T23,T30,T38,T42,T46,T51 · **Scope** UI_DESIGN, IMPLEMENTATION_LOG
- Walk every route and state in both directions.
- **Pass when** Complete screen reader, contrast, privacy and large text matrix.
- **Avoid** checking only english home.
- **Next** T57

## T57 Build Android and exercise offline restart on device.

- **Requires** T05 · **Scope** android, IMPLEMENTATION_LOG
- Build local debug target and test populated offline restart once T31 is ready.
- **Pass when** Capture build result separately from physical restart evidence.
- **Avoid** distribution signing.
- **Next** T58

## T58 Build unsigned iOS on macOS and exercise physical device checks.

- **Requires** T05 · **Scope** ios, IMPLEMENTATION_LOG
- Build unsigned on Mac and verify device journey where authorized.
- **Pass when** Record Xcode build and device outcome separately. Missing host stays blocked.
- **Avoid** claiming simulator proves biometrics.
- **Next** T59

## T59 Review logs, permissions, provider terms and identifiers.

- **Requires** T32,T53 · **Scope** RELEASE_CHECKLIST, IMPLEMENTATION_LOG
- Review every gate against intended release revision.
- **Pass when** Document IDs, privacy disclosures, source permissions and unresolved blockers.
- **Avoid** enabling unverified providers.
- **Next** T60

## T60 Complete README and list all outstanding gates.

- **Requires** T01 · **Scope** README, IMPLEMENTATION_LOG
- Summarize setup, commands, limitations and remaining task IDs.
- **Pass when** Follow steps from clean checkout and reconcile with release matrix. Update after later evidence.
- **Avoid** claiming release on documentation alone.
- **Next** Reconcile release evidence and report remaining gates.
