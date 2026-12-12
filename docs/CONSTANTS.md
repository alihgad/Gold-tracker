# Shared values and boundaries

These are product defaults unless a provider imposes stricter limits. Change the owning specification and its boundary tests together.

| Area | Value | Boundary |
|---|---|---|
|Currency and purity|EGP, 24/21/18 in display order|Reject other codes even on import|
|Amounts|100 piastres/EGP, 1000 mg/g|Positive transaction inputs, at most 2 and 3 fractional digits respectively|
|Numbers|9007199254740991 absolute maximum|Bound each amount, weight, cumulative field and persisted result after wide integer arithmetic. Text input up to 32 characters after trimming|
|Dates|UTC epoch milliseconds|Nonnegative trade time through injected now inclusive. Display in device zone|
|Names and notes|80 and 500 Unicode code points|Trim edges, empty means null|
|Preferences|Device ar or en, otherwise en. System theme|Mask off, onboarding step 0 incomplete, lock off for new installs|
|History|30 calendar days default, 7 or all|Today included. Start at local midnight N−1 days ago, convert boundaries to UTC|
|Pagination|50 transactions|Stable cursor by instant and ID|
|Quote body|1 MiB decoded|Reject before unbounded buffering|
|HTTP|5 s connect, 10 s receive|One cycle in flight, no background polling|
|Refresh|5 min foreground, cooldown 1/2/4/8/15 min|Respect later provider deadlines and quota resets|
|Freshness|2 hours for verified hourly sources|Exactly 2 hours fresh unless flagged. Over 5 minutes ahead invalid|
|Photos|5 MiB and 12 million pixels|Both limits inclusive, JPEG or PNG after normalization|
|Backup|55 bytes through 32 MiB, 100000 rows per array, depth 6|No truncation or partial export|
|Passphrase|1–1024 UTF-8 bytes|No trimming or normalization. See BACKUP_FORMAT for fixed envelope parameters|

A zero remaining basis with positive weight can result from a rounded partial allocation. Keep the weight. Average then displays zero, percentage stays unavailable. Use separate unavailable and zero states everywhere.
