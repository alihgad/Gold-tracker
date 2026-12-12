# Technical design

## Stack
Flutter stable, Dart, feature-based architecture; Riverpod state management, sqflite SQLite, Dio HTTP, go_router navigation, fl_chart charts, Flutter ARB localization, local_auth, image_picker, path_provider, flutter_secure_storage (device-local security settings as appropriate), share_plus and file_picker. Choose compatible versions after SDK inspection; add a maintained cryptography library for authenticated portable encryption. Separate presentation/application/domain/data; financial calculations are pure Dart and tested independently.

## SQLite and numeric representation

DATABASE.md defines authoritative v1 DDL, bounds, time representation and snapshot ordering. STATE_MANAGEMENT.md specifies write serialization and invalidation. Use schema constraints, parameterized queries, transactional migrations and atomic updates. Store money as integer piastres, weight as integer milligrams; use integer/BigInt intermediate arithmetic and deterministic rounding, never floating-point for money. Parse decimal strings precisely; up to 2 decimal places for EGP and 3 for grams. Enforce sensible bounds and reject invalid/overflowing input. Charts may use doubles only for rendering.

## Ledger algorithm
Replay transactions separately per karat in chronological order. Maintain remaining weight W, remaining cost C and cumulative realized gain R, plus lifetime purchases P and proceeds S.
- Buy w, total paid t: W += w; C += t; P += t.
- Sell w, proceeds t: require 0 < w <= W; allocated cost = roundHalfUp(C * w / W) in piastres; if w == W allocate all C. Update W -= w, C -= allocated cost, R += t - allocated cost, S += t. No negative quantity/cost. Zero holdings implies zero residual cost.
- Per-gram entry: total = roundHalfUp(input_price_piastres * weight_mg / 1000). Total entry: entered amount is canonical; do not recompute it from rounded unit price.
- Average purchase price = C * 1000 / W (display rounded, undefined if W == 0).
- Liquidation V = roundHalfUp(W * current dealer-buy price / 1000); unrealized U = V - C; unrealized percent = U / C * 100 if C > 0. Sum per-karat values for portfolio totals. If any held karat lacks a usable quote, total V and U are unavailable (or clearly marked partial separately), never zero. With no holdings V = U = 0.
- Total profit = R + U; total profit identity: S + V - P. Do not mix realized profits with remaining holding cost percentage. No percentage if denominator is zero.
- Replay after insert/edit/delete; validate proposed entire ledger inside a database transaction, roll back invalid mutations. Historical changes invalidate/rebuild affected derived snapshots from recorded quotes where possible. Prevent duplicate submissions.

## Historical chart
Persist validated quote sets and record snapshots when transactions change or new quotes are obtained. Use actual observations, not interpolated or invented historical prices. For rebuilding after historical edits, replay ledger as of each historical quote observation; use only quotes available at that observation, and mark missing/stale data. External historical imports are outside v1. Chart gaps are acceptable. No scheduled background tracking required.

## Security and backup
- local_auth is an optional UI access gate, not encryption of the SQLite file. Authenticate on launch/resume when lock is enabled; handle cancellation, unavailable enrollment and device credential fallback safely. Prevent permanent lockout on restore; never import biometric settings. Preserve an existing destination lock and default to off on a new device. Do not claim local DB is encrypted unless implemented and verified.
- Portable backup: versioned format containing ledger, quote/history data, settings and profile image (not secrets or device-bound lock state). Follow BACKUP_FORMAT.md for authenticated encryption (AES-256-GCM with fresh random nonce and salt and a vetted password KDF such as PBKDF2-HMAC-SHA256 with calibrated work factor; document parameters). Never invent cryptography. Require passphrase, warn that loss prevents recovery. No plaintext temp archives left behind.
- Import: authenticate before parsing untrusted contents; limit sizes and KDF parameters, validate version, structure and ledger invariants; reject malformed/tampered files. Preview replacement, confirm, then stage database and photo restoration with rollback/recovery on failure. Restore replaces local data (not merge) as a provisional product default. Preserve old data if anything fails.
- Configure Android backup/data extraction rules for persistent database and profile while excluding secrets, transient files and lock credentials; configure iOS persistent Application Support storage and backup eligibility. Verify actual OS behavior; transfer availability depends on OS/device/user settings. Explicitly explain that OS backups may leave the device under OS-managed backup settings. Manual encrypted export is independent.

## Deterministic rules

Use [interfaces](INTERFACES.md) and [limits](CONSTANTS.md). Round a signed ratio by rounding the absolute magnitude half up and restoring the sign. Compute percentage in basis points as rounded U × 10000 / C from aggregate piastres. Display basis points divided by 100 as a percentage. A missing held buy quote suppresses aggregate V, U, percentage and combined gain. Realized results, cost and lifetime flows remain exact. Per-karat projections remain visible for covered holdings.

Portfolio weight sums actual grams across karats without purity conversion. Compute the displayed average once from remaining cost and weight. Never reuse the display result for allocation. For preview insert the candidate in the proposed order and compare the candidate karat's realized amount immediately before and after its event. Validate the entire remainder separately. A valid backdated trade can change later allocations. Show the candidate delta distinctly from the updated lifetime result.

In v1 history uses local observations only. Market timestamps establish age, fetch instants establish availability. Trigger points on trade and changed batch events. Keep historical timestamps intact on import.

