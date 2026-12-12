# Acceptance and tests

## Financial tests (EGP examples)
1. Buy 5g 24k @ 6000 then 5g @ 7000: 10g, cost 65000, average 6500. Sell 3g @ 8000: proceeds 24000, realized +4500, remaining 7g/cost 45500. Quote dealer buy 7500: value 52500, unrealized +7000, combined +11500. Identity 24000 + 52500 - 65000 = 11500.
2. Sell remaining 7g @ 7000: remaining weight/cost 0, realized total +8000, unrealized 0. No divide by zero.
3. Buy 5g 24k @ 7000 + 5g @ 7200; buy 10g 21k @ 6000 and 10g 18k @ 5000: total 30g, cost 181000. Quotes 7500/6500/5300 respectively: value 193000, unrealized +12000, about 6.63%. Independent karat cost bases.
4. Fractional weight 1.125g at 6000.01: correct round-to-piastres total 6750.01. Total-mode purchase 3g for 100.00; sell 1g, 1g, 1g and prove allocated cost sums exactly to 100.00 with zero residual.
5. Reject zero/negative/overflow values, unsupported karat, excessive precision, oversell, and historical edits/deletes that cause a subsequent oversell. Rollback must preserve ledger. Test identical timestamps and stable ordering, realized losses, new buys after complete liquidation, changing input mode and duplicate submission.

## Integration / UI checks
- Onboarding appears only first launch; can skip optional name/photo; language/theme persist. Arabic RTL, English LTR, accessible navigation and localized validation.
- Buy/sell/edit/delete persist across relaunch and update all summaries. Offline ledger operations work even on first run without quotes.
- Provider normalization tests, price side direction, malformed data, partial coverage, timeout, rate limit, fallback, stale cache, missing cache, concurrent refresh and app lifecycle. No invented values in production. Verify live provider contract separately from fixtures.
- Analytics reflects observed quote dates and historical ledger; missing values shown as gaps. Editing history invalidates derived values. Privacy mode conceals all financial values including chart axes/tooltips as appropriate.
- Profile photo persists after picker temp file disappears; edit/remove; permissions handled. Biometric lock covers startup/resume, cancellation and unavailable hardware. No balances visible before unlock.
- Encrypted backup round-trip restores transactions, history, settings and profile; wrong password/tampered/unsupported/malformed/oversized file rejected without changes. Confirm replacement and recovery on failure. OS transfer tested where devices available; do not promise untested migration.
- Run formatting, analyze, unit/widget/integration tests; Android build and iOS build on supported host. Record commands and results; clearly distinguish simulated/fixture checks from real device checks.

## Completion evidence

Run TEST_PLAN.md alongside these checks. For each slice link task IDs to tests and log actual outcomes. Mark blocked, failed and passed separately. A functioning offline ledger with unavailable quotes meets offline behavior only. Live coverage requires an approved adapter and live verification. Release review requires both platforms and device evidence for lock, privacy, restore and migration claims.

## Exact edge results

| Input | Expected output |
|---|---|
|Buy 2 g total 200 EGP, sell 1 g for 80 EGP, quote 90 EGP/g|Cost 100, realized −20, value 90, unrealized −10, combined −30 EGP, unrealized −10.00%|
|Sell final gram in that example for 110 EGP, then buy 1 g for 75 EGP|Realized −10, remaining cost 75, lifetime spend 275 and proceeds 190 EGP|
|Buy 2 mg for 1 piastre, sell 1 mg for 1 piastre|Allocated 1, remaining cost 0, weight 1 mg, realized 0. Percentage unavailable|
|Two held karats each 1 mg with dealer buy 500 piastres/g|1 piastre per karat gives 2 in aggregate|
|Unrealized −1 piastre, cost 32 piastres|−312.5 basis points rounds to −313, displayed −3.13%|
|Buy 1 g at 100 then 1 g at 200, sell 1 g at 180 EGP|Realized 30, remaining cost 150 EGP. Moving sale between buys gives realized 80 and remaining cost 200|
|Starting with the sale between buys, move the first purchase after the sale|Reject and retain original order and balances|
|Sell last 1 g twice concurrently|Exactly one committed sale, zero remaining weight|
|Empty holdings and no prices|Zero value and unrealized, retain realized history, percentage unavailable|
|Maximum allowed value plus one or rounded zero total|Invalid before durable mutation|

For every accepted prefix verify W ≥ 0, C ≥ 0, and R = S − P + C for each karat. When valuation exists verify R + U = S + V − P. Compare replay of shuffled storage rows against stable order.
