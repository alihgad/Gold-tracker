# Token policy

Use the smallest context that preserves correctness and required evidence.

- Start from [CURRENT_STATE](CURRENT_STATE.md), the latest relevant [IMPLEMENTATION_LOG](IMPLEMENTATION_LOG.md) entry, and the selected ID in [TASKS](../TASKS.md). Read that ID in [TASK_DETAILS](TASK_DETAILS.md) and only its assigned minimum references in [MODEL_ASSIGNMENTS](MODEL_ASSIGNMENTS.md).
- Search for symbols, sections, and errors with targeted queries; inspect only relevant ranges. Avoid loading whole unchanged source files or repeating specification content already captured by a focused reference.
- Keep progress reports to changed paths, task IDs, commands and concise outcomes/counts, relevant errors, blockers, and next action. Do not repeat plans or include irrelevant successful output.
- Prefer sequential execution and one model per listed batch. Preserve all dependency ordering, mandatory slice checks, financial invariants, security review, and platform evidence. Token savings never justify omitting tests or weakening acceptance criteria.
- After interruption, read CURRENT_STATE, the latest log entry, checklist status, then inspect the current diff/status and rerun evidence interrupted or no longer trustworthy. Update the log and CURRENT_STATE only with verified facts. TASKS is the status authority.
- On handoff, pass only task IDs, relevant changed paths, decision ownership, dependency status, exact verification results, remaining blocker, and next actionable ID. Do not reload unchanged documents unless a decision requires them.
