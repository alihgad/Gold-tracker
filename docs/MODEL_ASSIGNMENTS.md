# Model assignments and execution batches

Use the documents in each row as the task's minimum context. Every completion criterion is the matching ID in [TASK_DETAILS](TASK_DETAILS.md); run the corresponding [TEST_PLAN](TEST_PLAN.md) checks and applicable slice gates. Dependencies are existing prerequisites in TASK_DETAILS. Additional documents are required only when resolving a named contract or ambiguity. Reasoning effort is low, medium, high, or very high.

## Batches

Execute batches sequentially when dependencies permit. Keep each continuous batch with its model to reduce context reloads. T32 may proceed independently after T01; T33 and test-only quote work may proceed while provider approval is blocked as specified in [IMPLEMENTATION_PHASES](IMPLEMENTATION_PHASES.md). Security-critical decisions and final review go to Astra.

| Batch | Tasks | Model / effort | Minimum documents | Batch notes |
|---|---|---|---|---|
|A — Verify and shell foundation|T01–T05|GPT-6 Luna / medium|AGENTS.md, TASK_DETAILS T01–T05, FILE_STRUCTURE.md, DEPENDENCIES.md, LOCALIZATION.md, TEST_PLAN.md|Verify partial work before changes; T02–T05 depend sequentially on prior IDs.|
|B — Financial ledger core|T06, T08–T12|GPT-6.3 Astra / very high|TASK_DETAILS, ARCHITECTURE.md, CONSTANTS.md, ACCEPTANCE.md, TEST_PLAN.md|T06–T12 follow dependencies. Astra owns rounding, replay, valuation and historical correctness.|
|C — Ledger type structure|T07|GPT-6.2 Sol / high|TASK_DETAILS, ARCHITECTURE.md, CONSTANTS.md, TEST_PLAN.md|Depends T06; hand directly to Astra at T08.|
|D — Database and committed state|T13–T17|GPT-6.2 Sol / high|TASK_DETAILS, DATABASE.md, INTERFACES.md, STATE_MANAGEMENT.md, TEST_PLAN.md|T13 can begin after T05; T14–T17 follow prerequisites.|
|E — Shell, preferences and profile|T18–T23|GPT-6 Luna / medium|TASK_DETAILS, UI_DESIGN.md, WIREFRAMES.md, LOCALIZATION.md, STATE_MANAGEMENT.md, TEST_PLAN.md|Follows T17. Escalate routing/state or privacy design decisions to Sol/Astra.|
|F — Trade flows and ledger presentation|T24–T31|GPT-6.2 Sol / high|TASK_DETAILS, ARCHITECTURE.md, ACCEPTANCE.md, STATE_MANAGEMENT.md, UI_DESIGN.md, LOCALIZATION.md, TEST_PLAN.md|T24–T25 user flow; T26–T27 financial validation; T28–T31 presentation and offline integration. Astra reviews any change to financial behavior.|
|G — Provider gates and contract|T32–T35|GPT-6.3 Astra / high|TASK_DETAILS, PRICES.md, API_CONTRACT.md, ERROR_HANDLING.md, TEST_PLAN.md|T32 evidence is provider-specific. T34/T35 remain disabled until their individual gates pass.|
|H — Quote storage, refresh and UI|T36–T39|GPT-6.2 Sol / high|TASK_DETAILS, DATABASE.md, API_CONTRACT.md, PRICES.md, STATE_MANAGEMENT.md, ERROR_HANDLING.md, UI_DESIGN.md, TEST_PLAN.md|T36–T39 ordered. Never enable an unapproved adapter; request Astra review for source direction/eligibility decisions.|
|I — Analytics|T40–T43|GPT-6.2 Sol / high|TASK_DETAILS, DATABASE.md, ARCHITECTURE.md, STATE_MANAGEMENT.md, UI_DESIGN.md, TEST_PLAN.md|T40–T43 ordered; financial projection changes require Astra review.|
|J — Device authentication|T44–T47|GPT-6.3 Astra / very high|TASK_DETAILS, SECURITY.md, STATE_MANAGEMENT.md, DEPENDENCIES.md, TEST_PLAN.md|T44–T47 ordered. Device availability is evidence, not grounds to waive checks.|
|K — Backup and restore|T48|GPT-6.3 Astra / very high|TASK_DETAILS, BACKUP_FORMAT.md, SECURITY.md, TEST_PLAN.md|Cryptographic format/vector ownership remains with Astra.|
|L — Backup integration and recovery|T49–T54|GPT-6.2 Sol / high|TASK_DETAILS, BACKUP_FORMAT.md, DATABASE.md, SECURITY.md, STATE_MANAGEMENT.md, TEST_PLAN.md|T49–T54 follow task dependencies; Astra reviews cryptographic, atomicity, and data-loss decisions before completion.|
|M — Release evidence and final review|T55–T60|GPT-6.3 Astra / high|TASK_DETAILS, ACCEPTANCE.md, TEST_PLAN.md, RELEASE_CHECKLIST.md, PERFORMANCE.md, SECURITY.md, IMPLEMENTATION_LOG.md|T55–T58 have prerequisite gates; T59–T60 reconcile all evidence. No release claim while gates remain open.|

## Per-task assignment register

“TD” means the matching [TASK_DETAILS](TASK_DETAILS.md) section; “TP” means the matching [TEST_PLAN](TEST_PLAN.md) slice. These references supply each task's completion criteria. Dependencies are exact TASK_DETAILS prerequisites.

| ID | Model (effort) | Minimum task references | Depends on | Completion criterion | Escalate when |
|---|---|---|---|---|---|
|T01|Luna (medium)|TD, IMPLEMENTATION_LOG|—|TD T01; TP slice 1|SDK/host evidence unavailable or environment state ambiguous.|
|T02|Luna (medium)|TD, FILE_STRUCTURE, IMPLEMENTATION_LOG|T01|TD T02; TP slice 1|Existing platform work may be overwritten or identifiers conflict.|
|T03|Luna (medium)|TD, DEPENDENCIES, pubspec.yaml/lockfile|T02|TD T03; TP slice 1|Dependency conflict, license/security concern, or lock resolution failure.|
|T04|Luna (medium)|TD, LOCALIZATION, WIREFRAMES|T03|TD T04; TP slice 1|Localization architecture or generated-code issue blocks shell.|
|T05|Luna (medium)|TD, TEST_PLAN, analysis_options.yaml|T04|TD T05; TP slice 1|Baseline failures cannot be isolated after two focused attempts.|
|T06|Astra (very high)|TD, ARCHITECTURE, CONSTANTS, ACCEPTANCE|T05|TD T06; TP slice 2|Any ambiguity in numeric bounds, parsing or rounding policy.|
|T07|Sol (high)|TD, ARCHITECTURE, CONSTANTS|T06|TD T07; TP slice 2|Model ordering affects accounting or lacks deterministic rule.|
|T08|Astra (very high)|TD, ARCHITECTURE, CONSTANTS, ACCEPTANCE|T07|TD T08; TP slice 2|Observed rounding differs from specified method.|
|T09|Astra (very high)|TD, ARCHITECTURE, ACCEPTANCE|T08|TD T09; TP slice 2|Any discrepancy in karat cost allocation or loss handling.|
|T10|Astra (very high)|TD, ARCHITECTURE, ACCEPTANCE|T09|TD T10; TP slice 2|Aggregate identity or residual accounting fails.|
|T11|Astra (very high)|TD, ARCHITECTURE, CONSTANTS, ACCEPTANCE|T10|TD T11; TP slice 2|Missing quote, sign, percentage or rounding semantics are unclear.|
|T12|Astra (very high)|TD, ARCHITECTURE, ACCEPTANCE, TEST_PLAN|T11|TD T12; TP slice 2|Historical candidate ordering or full-suffix validity is uncertain.|
|T13|Sol (high)|TD, DATABASE, TEST_PLAN|T05|TD T13; TP slice 3|Migration behavior risks existing data or target DB support is unclear.|
|T14|Sol (high)|TD, DATABASE, INTERFACES|T07,T13|TD T14; TP slice 3|Timestamp representation or schema mapping is ambiguous.|
|T15|Sol (high)|TD, DATABASE, STATE_MANAGEMENT, ARCHITECTURE|T12,T14|TD T15; TP slice 3|Transaction/replay ordering could violate ledger invariants.|
|T16|Sol (high)|TD, DATABASE, TEST_PLAN|T15|TD T16; TP slice 3|Failure injection cannot prove full rollback after reopen.|
|T17|Sol (high)|TD, STATE_MANAGEMENT, INTERFACES|T15|TD T17; TP slice 3|Committed-state/error handling conflicts with UI lifecycle.|
|T18|Luna (medium)|TD, UI_DESIGN, WIREFRAMES|T17|TD T18; TP slice 4|Guard can expose private data or routing state is unclear.|
|T19|Luna (medium)|TD, LOCALIZATION, UI_DESIGN, STATE_MANAGEMENT|T18|TD T19; TP slice 4|Persistence or OS theme behavior conflicts across platforms.|
|T20|Luna (medium)|TD, UI_DESIGN, WIREFRAMES|T19|TD T20; TP slice 4|Onboarding persistence changes required consent or privacy.|
|T21|Sol (high)|TD, DATABASE, SECURITY, UI_DESIGN|T20|TD T21; TP slice 4|Platform photo storage/copy atomicity or permission behavior is unclear.|
|T22|Luna (medium)|TD, UI_DESIGN, LOCALIZATION, SECURITY|T21|TD T22; TP slice 4|Masking leaks through semantics, logs, or shared presentation.|
|T23|Luna (medium)|TD, UI_DESIGN, LOCALIZATION, TEST_PLAN|T22|TD T23; TP slice 4|Accessibility defect implies structural design change.|
|T24|Sol (high)|TD, ARCHITECTURE, LOCALIZATION, STATE_MANAGEMENT|T12,T22|TD T24; TP slice 5|Input validation could diverge from domain rules.|
|T25|Sol (high)|TD, ARCHITECTURE, STATE_MANAGEMENT, ACCEPTANCE|T24|TD T25; TP slice 5|Single-flight/write uncertainty or exact totals differ.|
|T26|Astra (high)|TD, ARCHITECTURE, ACCEPTANCE|T25|TD T26; TP slice 5|Historical available-weight or sale preview differs from replay.|
|T27|Astra (very high)|TD, ARCHITECTURE, ACCEPTANCE, STATE_MANAGEMENT|T26|TD T27; TP slice 5|Concurrent revision/oversell correctness is not proven.|
|T28|Luna (medium)|TD, UI_DESIGN, LOCALIZATION|T27|TD T28; TP slice 5|History display ordering conflicts with replay ordering.|
|T29|Sol (high)|TD, ARCHITECTURE, DATABASE, STATE_MANAGEMENT|T28|TD T29; TP slice 5|Edit/delete changes historical accounting or rollback semantics.|
|T30|Luna (medium)|TD, ARCHITECTURE, UI_DESIGN|T29|TD T30; TP slice 5|Unavailable valuation could be mistaken for zero or hide realized values.|
|T31|Sol (high)|TD, ACCEPTANCE, TEST_PLAN|T30|TD T31; TP slice 5|Device/database evidence is missing or persisted results diverge.|
|T32|Astra (high)|TD, PRICES, API_CONTRACT, IMPLEMENTATION_LOG|T01|TD T32; TP slice 6|Provider terms, data rights, direction or quotas remain uncertain.|
|T33|Sol (high)|TD, API_CONTRACT, PRICES|T05|TD T33; TP slice 6|Contract fields cannot be safely normalized.|
|T34|Astra (high)|TD, PRICES, API_CONTRACT|T32,T33|TD T34; TP slice 6|Primary source gate or dealer-side mapping is not explicitly supported.|
|T35|Astra (high)|TD, PRICES, API_CONTRACT|T32,T33|TD T35; TP slice 6|Fallback approval, side mapping or response semantics unresolved.|
|T36|Sol (high)|TD, DATABASE, API_CONTRACT, PRICES|T13,T33|TD T36; TP slice 6|Batch ranking could mix sources or violate freshness rules.|
|T37|Sol (high)|TD, PRICES, ERROR_HANDLING, STATE_MANAGEMENT|T36|TD T37; TP slice 6|Lifecycle, retry or provider quota behavior uncertain.|
|T38|Luna (medium)|TD, UI_DESIGN, LOCALIZATION, API_CONTRACT|T30,T37|TD T38; TP slice 6|Attribution, quote time or valuation semantics could mislead.|
|T39|Sol (high)|TD, ERROR_HANDLING, API_CONTRACT, TEST_PLAN|T38|TD T39; TP slice 6|Failure path corrupts valid cache or contacts disabled provider.|
|T40|Sol (high)|TD, ARCHITECTURE, DATABASE, STATE_MANAGEMENT|T15,T36|TD T40; TP slice 7|Event order/point calculation changes financial results.|
|T41|Sol (high)|TD, DATABASE, ARCHITECTURE, ACCEPTANCE|T40|TD T41; TP slice 7|Historical invalidation or transactional recovery is uncertain.|
|T42|Luna (medium)|TD, UI_DESIGN, LOCALIZATION, ACCESSIBILITY|T41,T22|TD T42; TP slice 7|Chart conversion changes money or privacy/accessibility behavior.|
|T43|Sol (high)|TD, ARCHITECTURE, SECURITY, TEST_PLAN|T42|TD T43; TP slice 7|Hidden values can leak through semantics or calculated projections.|
|T44|Astra (very high)|TD, SECURITY, DEPENDENCIES|T18|TD T44; TP slice 8|Native permission/authentication behavior or plugin host is uncertain.|
|T45|Astra (very high)|TD, SECURITY, STATE_MANAGEMENT|T44|TD T45; TP slice 8|Auth errors, enrollment, fallback or policy writes are ambiguous.|
|T46|Astra (very high)|TD, SECURITY, STATE_MANAGEMENT|T45|TD T46; TP slice 8|Any private frame, lifecycle race or unauthorized resume.|
|T47|Astra (very high)|TD, SECURITY, TEST_PLAN|T46|TD T47; TP slice 8|Physical evidence unavailable or native behavior fails.|
|T48|Astra (very high)|TD, BACKUP_FORMAT, SECURITY|T05|TD T48; TP slice 9|Cryptographic primitive, nonce, KDF or vector cannot be independently validated.|
|T49|Sol (high)|TD, BACKUP_FORMAT, DATABASE, SECURITY|T17,T21,T36,T48|TD T49; TP slice 9|Plaintext exposure, snapshot consistency or key handling risk.|
|T50|Sol (high)|TD, BACKUP_FORMAT, DATABASE, SECURITY|T49|TD T50; TP slice 9|Untrusted payload bounds or validation ordering uncertain.|
|T51|Sol (high)|TD, BACKUP_FORMAT, DATABASE, SECURITY|T41,T46,T50|TD T51; TP slice 9|Replacement can lose data, bypass lock or bind stale confirmation.|
|T52|Sol (high)|TD, BACKUP_FORMAT, DATABASE, TEST_PLAN|T51|TD T52; TP slice 9|Failure injection does not prove old-or-new atomic state.|
|T53|Astra (high)|TD, SECURITY, BACKUP_FORMAT|T21,T45|TD T53; TP slice 9|Platform exclusion rules could transfer secrets or private staging.|
|T54|Sol (high)|TD, BACKUP_FORMAT, SECURITY, TEST_PLAN|T52,T53|TD T54; TP slice 9|Device/OS evidence or restored state comparison is incomplete.|
|T55|Astra (high)|TD, TEST_PLAN, ACCEPTANCE|T31,T39,T43,T47,T52|TD T55; TP slice 10|Counts, skipped targets, or release gate coverage disagree.|
|T56|Astra (high)|TD, UI_DESIGN, LOCALIZATION, SECURITY, TEST_PLAN|T23,T30,T38,T42,T46,T51|TD T56; TP slice 10|Accessibility, localization or privacy gate remains ambiguous.|
|T57|Sol (medium)|TD, TEST_PLAN, IMPLEMENTATION_LOG|T05|TD T57; TP slice 10|Android host/build/device evidence unavailable or misleading.|
|T58|Sol (medium)|TD, TEST_PLAN, IMPLEMENTATION_LOG|T05|TD T58; TP slice 10|Mac/Xcode or physical device unavailable; keep explicitly blocked.|
|T59|Astra (very high)|TD, SECURITY, PRICES, RELEASE_CHECKLIST|T32,T53|TD T59; TP slice 10|Any privacy, provider rights, identifier or security gate unresolved.|
|T60|Astra (high)|TD, RELEASE_CHECKLIST, IMPLEMENTATION_LOG, TEST_PLAN|T01|TD T60; TP slice 10|README/evidence reconciliation implies unsupported readiness claim.|

## Handoffs

Escalate immediately when scope or financial/security semantics conflict with the governing reference. For implementation uncertainty, make at most two focused attempts, preserve logs and evidence, then hand off with the smallest reproducible case. Astra decisions supersede implementation convenience but do not silently change specifications; unresolved high-impact decisions stay blocked. Do not omit tests, fixtures, review, platform evidence, or explicit blockers to shorten model context.
