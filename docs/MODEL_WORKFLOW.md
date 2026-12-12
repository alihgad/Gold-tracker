# Handoff procedure

## Startup and context loading

For implementation, read in order: [AGENTS](../AGENTS.md), [CURRENT_STATE](CURRENT_STATE.md), latest [IMPLEMENTATION_LOG](IMPLEMENTATION_LOG.md), [TASKS](../TASKS.md), [IMPLEMENTATION_PHASES](IMPLEMENTATION_PHASES.md), then this workflow. Load only selected task documents from [MODEL_ASSIGNMENTS](MODEL_ASSIGNMENTS.md), [TASK_DETAILS](TASK_DETAILS.md), and focused tests/references. Read broader documents only to resolve a real dependency or ambiguity. Planning-only sessions follow [TOKEN_POLICY](TOKEN_POLICY.md) and do no implementation.

Model choice, batch boundaries, effort, and escalation are in [MODEL_ASSIGNMENTS](MODEL_ASSIGNMENTS.md). Keep consecutive related work with its assigned model; hand off at a task or batch boundary with IDs, paths, exact checks/results, unresolved decisions, and next dependency. Astra owns financial correctness, cryptography, critical security decisions, and final review. Sol owns complex implementation/integration; Luna owns routine UI, localization, reusable components, and straightforward tests. Escalate boundary decisions to Astra; after two focused failed attempts, record the blocker and continue independent work.

Report only completed IDs with evidence, concise command/test counts, relevant errors, blockers, and next ID. Do not repeat plans or dump unchanged files. After interruption, recover from CURRENT_STATE and the latest log entry; inspect current changes, rerun interrupted evidence, and continue at the first actionable unchecked ID. TASKS remains the status authority.

Planning authority ends at Markdown. Only start implementation when explicitly requested. Do not interpret a checklist as permission to publish, sign, upload data or contact vendors.

1. Read [instructions](../AGENTS.md), [product](PRODUCT.md), [architecture](ARCHITECTURE.md), [prices](PRICES.md) and [acceptance](ACCEPTANCE.md). Then inspect [log](IMPLEMENTATION_LOG.md), [checklist](../TASKS.md), [phases](IMPLEMENTATION_PHASES.md) and [task details](TASK_DETAILS.md).
2. Inspect existing changes first. Treat the scaffold, translations and ledger as partial work. Locate relevant paths using [layout](FILE_STRUCTURE.md). Reuse passing work. Never regenerate the scaffold to make paths match a document.
3. Select the earliest actionable ID. Check its prerequisites and evidence. If it already exists, test it before closing it. If a required external check is unavailable, keep the ID open with the precise missing evidence. Continue with the next independent contract. Disabled adapters are a supported state.
4. For each change reproduce the target case, make one bounded change and repeat the focused check. Fix failed prerequisites before dependent changes. Keep fixtures in tests. No placeholder balances, empty handlers, suppressed tests or exceptions swallowed as success.
5. Append ID, revision or working tree description, paths, command, result, test counts, platform, blocked evidence and next ID. Use synthetic examples only. Check the box after the ID passes. Run full [slice checks](TEST_PLAN.md) at each boundary and reopen affected IDs on regressions.
6. Resume by reading this record and comparing actual changes with the last known pass. Retest anything interrupted. Conclude with [release review](RELEASE_CHECKLIST.md). A completed handoff can still list blocked release items.

## Decision ownership

| Decision | First reference | Supporting detail |
|---|---|---|
|Scope and journeys|PRODUCT|UI_DESIGN, WIREFRAMES, DESIGN_SYSTEM, LOCALIZATION|
|Money and units|ARCHITECTURE|CONSTANTS, ACCEPTANCE|
|Data and queries|DATABASE|INTERFACES, STATE_MANAGEMENT, PERFORMANCE|
|Network eligibility|PRICES|API_CONTRACT, ERROR_HANDLING|
|Portable data|BACKUP_FORMAT|SECURITY, DATABASE|
|Toolchain|DEPENDENCIES|FILE_STRUCTURE|
|Completion|ACCEPTANCE|TEST_PLAN, RELEASE_CHECKLIST|

Explicit user instructions take priority. If two documents disagree within one area, use its first reference and record the discrepancy. If the decision affects data loss, access, pricing rights or accounting and remains unresolved, block only that operation. Never silently change the financial method.
