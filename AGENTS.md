# Gold Tracker — agent instructions

## Mission
Build a production-quality, offline-first Flutter mobile app for tracking personal physical gold holdings in Egypt. Android and iOS; no account, mandatory backend, analytics, or cloud database. Read `docs/PRODUCT.md`, `docs/ARCHITECTURE.md`, `docs/PRICES.md`, and `docs/ACCEPTANCE.md` before coding. These documents define the scope. `TASKS.md` is the implementation checklist.

## Workflow
- Inspect the working directory and installed Flutter/Dart tooling first. If only planning files exist, initialize the Flutter project in this directory (preserve these documents). Do not overwrite existing work. Use a provisional app identifier if none exists; document it before release.
- Verify package compatibility against the installed stable Flutter SDK. Commit the application lockfile. Avoid unnecessary dependencies and generated boilerplate.
- Implement in vertical slices, run `dart format`, `flutter analyze`, and `flutter test` after each slice. Run available Android/iOS builds and report actual results; iOS compilation requires macOS/Xcode. Never claim tests or API probes passed if not executed.
- Keep the checklist current; record decisions and blockers in `docs/IMPLEMENTATION_LOG.md`. If a provider is inaccessible, continue using test fixtures only in tests, and deliver a clear unavailable state in production.
- Do not publish, sign, deploy, push, or create paid accounts without explicit approval. Do not embed secrets. Keep user data out of logs and requests.
- Use English for code and documentation; localize all user-facing strings (Arabic/English). Prefer readable, tested code over speculative abstractions.
- Scope exclusions: price alerts, manual price input, PDF/Excel reports, additional currencies or karats, cloud sync, accounts. Do not add them without approval.

## Start and resume

For planning-only work, read [TOKEN_POLICY](docs/TOKEN_POLICY.md), [CURRENT_STATE](docs/CURRENT_STATE.md), and requested planning references. Do not implement.

For implementation, use this minimal startup sequence: this file, [MODEL_WORKFLOW](docs/MODEL_WORKFLOW.md), [CURRENT_STATE](docs/CURRENT_STATE.md), [IMPLEMENTATION_LOG](docs/IMPLEMENTATION_LOG.md), [TASKS](TASKS.md), and [IMPLEMENTATION_PHASES](docs/IMPLEMENTATION_PHASES.md). Load task-specific documents from [MODEL_ASSIGNMENTS](docs/MODEL_ASSIGNMENTS.md), [TASK_DETAILS](docs/TASK_DETAILS.md), and the task's focused tests; load more only when required. Product scope and verification gates apply throughout.

Run the commands in docs/TEST_PLAN.md after each slice. Keep working through independent tasks when a gate is blocked. Do not declare release readiness with unresolved gates.

## Planning boundary and reading map

A planning request authorizes documentation only. Do not run builds, install packages, modify application files or change Git state during planning. When implementation is explicitly requested, begin with [model workflow](docs/MODEL_WORKFLOW.md) and [task instructions](docs/TASK_DETAILS.md). The workspace already contains partial Flutter work. Verify it before marking any ID complete. The [release checklist](docs/RELEASE_CHECKLIST.md) describes evidence, never authorization to distribute.

## Efficient execution

Use [TOKEN_POLICY](docs/TOKEN_POLICY.md) for context and progress discipline and [MODEL_ASSIGNMENTS](docs/MODEL_ASSIGNMENTS.md) for batching, ownership and escalation. Preserve every dependency, evidence gate, test, scope exclusion, financial rule and security requirement. Resume from CURRENT_STATE and the latest log, then verify workspace evidence; never infer completion from files alone.

## Flutter hot reload rule

Source: official rule from `flutter/agent-plugins` (`rules/flutter-hot-reload.md`), per https://docs.flutter.dev/ai/get-started — configured via the Dart MCP server in `opencode.json`.

Whenever you edit or modify any `.dart` file under `lib/` in this project:

1. **When to Skip**:
   - **Files Outside `lib/`**: Only trigger hot reload or hot restart for edits under `lib/`. Do not trigger when modifying files in other directories (e.g., `test/**`, `integration_test/**`, `benchmark/**`, `test_driver/**` or `example/**`).
   - **Comments & Documentation**: Do not trigger hot reload or hot restart when changes only affect comments, docstrings, or whitespace.

2. **Discover & Connect**:
   - Discover active running application instances using the `dtd` MCP Tool (or `list_running_apps` / `vm_service`) from the Dart MCP server.

3. **Trigger Hot Reload / Hot Restart**:
   - Execute the `hot_reload` MCP tool immediately after making changes to UI widgets (including `build` methods of stateful widgets) or simple methods.
   - Execute the `hot_restart` MCP tool if fundamental logic, state initialization (e.g., `initState`), global/static state, or `main()` was modified.
