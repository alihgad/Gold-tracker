# Execution and recovery

TASKS.md is the only progress list. Each numbered section is a slice. Work through its IDs in order. Read the corresponding test cases before implementation. Add dependencies as needed and update the lockfile. Keep the app runnable at each boundary.

| Slice | Depends on | Exit evidence |
|---|---|---|
|1|None|Localized shell launches and smoke test passes|
|2|1|Pure Dart examples match exactly|
|3|2|Device SQLite retains valid mutations and rolls back invalid ones|
|4|1,3|Onboarding and preferences survive process death|
|5|2–4|Offline buy through final sale and edit works|
|6|3,5|Provider contract tests and separately recorded live checks|
|7|5, normalized price storage|Charts reproduce recorded observations|
|8|4|No private frame before authentication|
|9|3–8 local contracts|Restored state matches export except device settings|
|10|All|Evidence per platform and explicit remaining blockers|

Run targeted tests per change. At slice boundaries run the commands in AGENTS.md. Keep failed or unverified IDs unchecked. Record blocked dependencies, proceed with independent work and retry before final review. A blocked feed still allows testing history against injected observations. A missing Mac only blocks Apple-specific verification.

On resume read AGENTS.md, the four scope documents, latest log and checklist. Compare git status and diff with logged work. Reproduce the last failure or rerun the last passing targeted test. Resume the first actionable unchecked ID. Never regenerate over existing platform files or replace working code to match a sample.

At each stop append date, IDs, changed paths, commands with actual outcomes, unresolved issues and next ID. Use only synthetic data in evidence.

## Alternate paths

[Individual IDs](TASK_DETAILS.md) give finer dependencies than the table. T01–T12 start with verification of prior partial work. T13 can begin after T05. T32 is independent of platform builds. T33 and T36–T43 can use injected test batches without T34 or T35. T44 starts after guarded routing. T48 can begin once the toolchain is verified. T57 and T58 allow early build checks, with full evidence only after the required journeys exist. T55 and T56 can run subsets early. A partial run never closes a full gate. T60 can record blockers without declaring release readiness.
