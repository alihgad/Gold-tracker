# Failure policy

Return a stable reason, optional field and optional conflicting record ID to application state. Map to localized copy at presentation. Never show native exception text, raw responses or user data in diagnostics. Cancellation is a normal outcome.

| Reason | Visible message key | Recovery and invariant |
|---|---|---|
|invalidAmount / precision / overflow|invalid / precision / overflow|Focus field, retain draft. Refuse a zero rounded total|
|futureTime / ambiguousTime|future / invalidTime|Require valid local instant. For repeated local times show offset choices|
|insufficient / laterConflict|oversell / historyConflict|Highlight weight or date. Do not mutate dependent trades|
|revisionChanged|changed|Reload and repeat preview before confirmation|
|notFound|missingRecord|Clear obsolete route, refresh list|
|openFailed / migrationFailed|storageFailed|Cover data and retry opening. Never create a replacement over failed storage|
|writeFailed / diskFull|saveFailed / diskFull|Roll back, retain draft. Verify commit status by ID before retry|
|noNetwork / timeout|offline / timeout|Keep prior valid set and show attempted refresh separately|
|quota|rateLimit|Disable until server deadline and cooldown have elapsed|
|malformedQuote / unknownUnit / disabled|unavailable|Skip source for this cycle. Never overwrite valid data|
|missingSide|unavailable|Suppress that side only. Valuation requires dealer buy|
|denied / unavailableCamera|permission / cameraUnavailable|Allow another picker or skip. Preserve prior photo|
|invalidPhoto / largeFile|invalidPhoto / tooLarge|Reject before persistent replacement|
|authCanceled / noEnrollment|unlock / enroll|Keep opaque cover and retry or system credentials|
|policyReadFailed|lockFailed|Stay covered. Retry secure read. Never infer lock disabled|
|passphraseMismatch|mismatch|No file generated|
|tampered / wrongPassphrase|badBackup|Identical error. No preview or data change|
|badVersion / invalidPayload|unsupported / invalidBackup|Reject whole file without writing|
|cancelShare / cancelPicker|No alert|Dispose pending data and stay on caller|
|restoreFailed|restoreFailed|Roll back before commit. If commit already succeeded, retry reload without repeating replacement|

Inject every reason in its owning task. Verify button availability, unchanged durable state on rejection, screen reader announcement and retry behavior. Unknown failures use failed and an explicit safe retry only when the outcome is known.

## Price-feed diagnostics

Debug builds write `gold_tracker.prices` events to the IDE/debug console. They
identify a disabled provider, request start, HTTP status, elapsed time, safe
content type, response byte count, normalized quote values, selected batch, and
stable failure category. They never include raw response bodies, response
headers that can act as validators, exception text, profile data, or holdings.
Release builds do not emit these diagnostic events. A disabled provider means
no network request was attempted; this is distinct from an API failure.
