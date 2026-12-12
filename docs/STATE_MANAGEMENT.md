# State and consistency

Use Riverpod providers without code generation. Inject database, clock, HTTP client, authenticator and file pickers. Replace them in tests. Use one database connection per process.

| Provider | Contract |
|---|---|
|preferencesProvider|AsyncNotifier loads typed settings and persists changes before reporting success|
|lockProvider|Starts covered until local policy is known. Exposes covered, challenging, locked or open|
|ledgerProvider|AsyncNotifier returns immutable ordered trades. insert, update and remove pass through a single write queue|
|quotesProvider|AsyncNotifier exposes last selected set, attempt status and refresh. Keep cache visible on failure|
|portfolioProvider|Pure projection of ledger and selected quotes, shared by Home and Portfolio|
|timelineProvider|Derives points from committed trades and observations. Cache by database revision and range|
|backupProvider|Serializes export and replacement with writes. Publish progress, cancellation or typed failure|

Use replay(trades) for validation and value(positions, quotes) for totals. Preview against the proposed chronological sequence including later trades. Return the realized delta at the candidate sale. For new trades sort after existing ties. Keep original ID on edits. Repeat validation within the write transaction. Disable submission until completion. Preserve entered text on error.

Only publish after commit. Invalidate all affected projections together. Ignore earlier asynchronous reads using a revision counter. During restore suspend refresh, drain writes, discard pending network results from earlier revisions, reset navigation and reload all providers behind the cover. Leave prior state intact on failure. Never treat loading or database failure as an empty account.

On inactive cover immediately. On background require a new unlock if enabled. Serialize authentication prompts and suppress recursive resumes from the native prompt. Require successful system authentication before enabling or disabling. Allow OS credential fallback. Cancellation retains cover with retry. If unavailable explain device enrollment recovery without exposing data. Cover picker transitions too. Dispose lifecycle listeners and timers.

## Navigation and concurrency

Resolve secure policy before private reads reach the widget tree. Resolve onboarding only after authorization. Remember a pending internal destination without private parameters until both gates pass. A different restored database clears that destination and tab history. On initial policy or storage failure show retry under the cover.

Serialize trade, preference, quote and photo commits. Bind previews to the current revision and refresh them after a committed change. Capture a restore generation at refresh start. Ignore pre-restore responses after generation changes. For concurrent submissions, accept one operation per form until it completes. On unknown commit outcome reconcile the saved ID before a retry. See [failure mapping](ERROR_HANDLING.md).
