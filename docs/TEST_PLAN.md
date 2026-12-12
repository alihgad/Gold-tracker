# Verification matrix

Run ACCEPTANCE.md in full. Keep automated tests deterministic with fake time, injected transport and temporary databases. Exercise real sqflite and platform plugins on supported targets. Record host, build mode, test counts and failures separately from device observations.

| Slice | Action | Expected evidence |
|---|---|---|
|1|Fresh install in both locales, stop and restart|No counter demo, correct reading order and persistent selection|
|2|Acceptance 1–5, 1 mg at 5 EGP/g and 4.99 EGP/g|Half piastre becomes one, smaller rounds to zero and is rejected|
|2|Buy 3g for 100 EGP then sell three equal weights|Allocations 3333, 3334, 3333 piastres|
|2|Same-time buy then sale, reverse IDs, overflow and Arabic inputs|Stable original order succeeds, reversed fails, overflow refused, localized equivalents identical|
|3|Delete purchase supporting later sale or throw after write|All rows and snapshots unchanged after reopening|
|4|Skip, restart, pick image then delete picker temp, deny camera|No repeated onboarding, private copy survives, denial recoverable|
|5|Backdate sale before purchase, double tap valid save, change mode|No invalid write, one valid write, old amount cleared|
|6|Replay API examples, reversed summary, missing 18K while held, malformed unit|Dealer row wins, incomplete total unavailable, valid cache retained|
|6|Concurrent resume and refresh, 429, timeout, 304, background|One active request, cooldown respected, timestamp unchanged on 304, no polling in background|
|6|Two hours then one millisecond older, unknown timestamp, offline cold start|Fresh at boundary then stale, unknown labeled, empty cache never zeroes holdings|
|7|Trade before first fetch, later edit, missing side and range switch|Gap before observation, deterministic recalculation, earlier balances retained|
|8|Cold start, app switcher, canceled prompt, unavailable biometrics, system fallback|No private frame, retry works and only authenticated access succeeds|
|9|Round trip both platforms, flip header, tag and payload bytes, wrong password, huge count, bad image|Valid restore matches canonical data, failures preserve prior DB and photo|
|9|Kill before and after commit, simulate disk full, cancel preview|Old or new complete state, no broken references|
|10|320 and 600 logical pixels, 200% text, both themes and locales, TalkBack and VoiceOver|No overflow, readable focus order, hidden values absent in semantics|

At each boundary run dart format lib test (include integration_test when present), flutter analyze and flutter test. Run flutter test integration_test -d DEVICE_ID when a target is available. Run flutter build apk --debug for local verification and flutter build ios --no-codesign on macOS. No distribution signing. Report unsupported targets separately. Never infer physical device coverage from mocks.

## Cross-document checks

- T01–T05 verify existing work before scaffolding. Record all failures and skipped targets. Generate localization in the future implementation session only.
- T06–T17 run the added [edge cases](ACCEPTANCE.md), then exercise [repository operations](DATABASE.md) with a real temporary database and reopen after each rollback.
- T18–T31 and T56 traverse every [wireframe](WIREFRAMES.md) and [state](UI_DESIGN.md) including interrupted pickers. Inject the [failure matrix](ERROR_HANDLING.md) at the owning layer.
- T32–T43 compare [batch ranking](API_CONTRACT.md) at expiry minus one millisecond, equality and plus one millisecond. Validate a quote arriving after a historic sale and a changed batch at the same event time. Check UTC range boundaries across local offset changes.
- T44–T54 cover [security transitions](SECURITY.md), portable example, header length, invalid count, duplicate keys, unknown source and stale confirmation. Independently derive a fixed envelope using test-only synthetic values. Compare bytes and require two real exports of identical content to differ.
- T55–T60 collect [performance](PERFORMANCE.md) results and reconcile [release evidence](RELEASE_CHECKLIST.md). For manual cases record expected, observed, device, OS, build revision and outcome. Redact every personal value.
