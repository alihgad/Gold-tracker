# Application boundaries

These signatures describe planned behavior. Keep existing equivalent public APIs when they satisfy the same tests. Monetary integers are piastres, weights mg and times UTC milliseconds. A question mark indicates absence. Collections returned across layers are immutable snapshots. A Future completes once with the stated type or a typed failure from ERROR_HANDLING.

| Owner | Operation | Result and guarantees |
|---|---|---|
|Clock|nowMs()|int injected UTC time|
|Decimal|parseAmount(String text, required int decimals)|int, exact accepted grammar in LOCALIZATION|
|Decimal|roundedProduct(int a, int b, int divisor)|int, positive divisor, half ties away from zero|
|Ledger|replay(Iterable<Trade> trades)|Map<int, Position> including empty karats. Refuse duplicate IDs and negative chronological holdings|
|Ledger|value(Map<int, Position> positions, Map<int, int> dealerBuys)|Summary with nullable value, unrealized, combined and basisPoints|
|Ledger|preview(List<Trade> current, Mutation proposal, int nowMs)|Preview, including first invalid transaction ID on historical conflict via failure|
|TradeRepository|history(Filter filter, Cursor? before, int limit)|Future<List<TradeRecord>> in descending order|
|TradeRepository|apply(Mutation change, int expectedRevision)|Future<LedgerSnapshot> after commit only|
|GoldPriceProvider|fetch(String? etag)|Future<FetchResult> containing validated batch or unchanged response|
|QuoteRepository|select(int asOfMs)|Future<Selection> from whole eligible sets|
|RefreshController|refresh(Trigger reason)|Future<Selection> shared by concurrent callers|
|Timeline|derive(List<Trade> trades, List<QuoteSet> sets, Range range)|List<Point> computed before range filter|
|SettingsRepository|load() and save(Preferences next, int expectedRevision)|Future<Preferences> with portable values and private photo reference|
|PhotoStore|stage(PickedFile input) and discard(PhotoRef ref)|Future<PhotoRef> and Future<void> in private storage|
|LockController|challenge(AuthReason reason)|Future<AuthOutcome> success, canceled, unavailable or failed|
|BackupController|export(String passphrase, Destination target)|Future<TransferOutcome> handed off, saved or canceled|
|BackupController|inspect(BoundedInput source, String passphrase)|Future<RestorePreview> counts, opaque token and revision|
|BackupController|replace(PreviewToken token, int expectedRevision)|Future<void> after atomic replacement and reload|

## Record shapes

- Trade holds id, timeMs, kind, karat, mg, input and mode. Derive total exactly. TradeRecord adds note, createdAtMs and updatedAtMs. The SQL codec checks total against the stored total. Draft omits ID and metadata. Mutation is add(draft), edit(id,draft) or remove(id).
- Position holds mg, cost, realized, purchases and proceeds. Summary.holdings aggregates those fields. LedgerSnapshot holds revision, records and positions. Filter has optional kind and karat. Cursor holds timeMs and ID.
- Preview carries availableMg before mutation, normalized total, allocated cost and sale delta when applicable, projected positions and base revision. A removal has no candidate amount. Revalidate on save even when revision matches.
- QuoteSet holds source, fetch time and one to three entries keyed by karat. Each entry holds optional dealer, market time and sides, plus provider stale flag. Selection holds optional batch, freshness and separate attempt failure. Trigger is launch, resume, manual or timer.
- Point carries atMs, source set ID, cost, realized, nullable value and unrealized, and status. Range is week, month or all. Preferences follow BACKUP_FORMAT plus local photo filename. Revision is a process-local counter advanced on successful changes, never restored from input. Reset pending tokens on cancel, restart or revision change.
