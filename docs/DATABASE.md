# SQLite version 1

Use sqflite version 1, enable foreign_keys in onConfigure on every connection. Run these statements individually in onCreate. Store all instants as UTC milliseconds since epoch. This replaces the draft text timestamp convention. Bind integers only after validation. Reject future trades. Default to current local time, convert once. Bound individual positive numeric inputs, stored totals and cumulative financial and weight results to 9007199254740991. Use BigInt before checking bounds. Reject zero rounded totals. Validate names up to 80 and notes up to 500 Unicode code points.

```sql
CREATE TABLE transactions (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 kind TEXT NOT NULL CHECK(kind IN ('buy','sell')),
 karat INTEGER NOT NULL CHECK(karat IN (18,21,24)),
 weight_mg INTEGER NOT NULL CHECK(weight_mg BETWEEN 1 AND 9007199254740991),
 total_piastres INTEGER NOT NULL CHECK(total_piastres BETWEEN 1 AND 9007199254740991),
 input_mode TEXT NOT NULL CHECK(input_mode IN ('per_gram','total')),
 input_price_piastres INTEGER NOT NULL CHECK(input_price_piastres BETWEEN 1 AND 9007199254740991),
 occurred_at_utc INTEGER NOT NULL, note TEXT CHECK(length(note)<=500),
 created_at_utc INTEGER NOT NULL, updated_at_utc INTEGER NOT NULL,
 CHECK(input_mode!='total' OR input_price_piastres=total_piastres)
);
CREATE INDEX replay_order ON transactions(karat,occurred_at_utc,id);
CREATE TABLE quote_sets (
 id INTEGER PRIMARY KEY, source TEXT NOT NULL, fetched_at_utc INTEGER NOT NULL,
 UNIQUE(source,fetched_at_utc)
);
CREATE TABLE gold_prices (
 set_id INTEGER NOT NULL REFERENCES quote_sets(id) ON DELETE CASCADE,
 karat INTEGER NOT NULL CHECK(karat IN (18,21,24)),
 dealer TEXT, quoted_at_utc INTEGER,
 dealer_buy_piastres_per_gram INTEGER CHECK(dealer_buy_piastres_per_gram>0),
 dealer_sell_piastres_per_gram INTEGER CHECK(dealer_sell_piastres_per_gram>0),
 stale INTEGER NOT NULL CHECK(stale IN (0,1)),
 CHECK(dealer_buy_piastres_per_gram IS NOT NULL OR dealer_sell_piastres_per_gram IS NOT NULL),
 CHECK(dealer_buy_piastres_per_gram<=dealer_sell_piastres_per_gram),
 PRIMARY KEY(set_id,karat)
);
CREATE TABLE portfolio_snapshots (
 at_utc INTEGER PRIMARY KEY, set_id INTEGER REFERENCES quote_sets(id),
 remaining_cost_piastres INTEGER NOT NULL, estimated_value_piastres INTEGER,
 realized_piastres INTEGER NOT NULL, unrealized_piastres INTEGER,
 status TEXT NOT NULL CHECK(status IN ('fresh','stale','unknown','unavailable'))
);
CREATE TABLE settings (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL);
```

Store locale, theme, hideAmounts, onboardingStep, onboardingComplete, name and photo filename as JSON scalar settings. Keep lock state outside SQLite. Read trades with SELECT * FROM transactions ORDER BY occurred_at_utc,id. Preserve IDs during restore. Inside one transaction apply proposed change, verify input mode arithmetic and replay all trades, then rebuild derived points before commit. Use only the transaction handle. Reject downgrades. For later versions add ordered upgrades tested from each prior schema without dropping user data.

Store one batch per changed observation including source, market times, stale flags, dealer and prices. Skip unchanged repeats and 304s. Build one point per distinct trade or fetch instant, including every trade and eligible batch through that instant. Select using API_CONTRACT evaluated at that instant. Never backfill before fetch. For stale or unknown show marked points and break fresh lines. Missing valuation yields a gap while realized stays available. Break lines across freshness expiry. Filter range after replay so earlier holdings count. Rebuild snapshots on import.

## Repository query plan

Use explicit columns from the schema, positional parameters for values and a fixed list for optional clauses. Every multi-table read requiring a consistent view uses one transaction. Bind lowercase kind and mode strings exactly as in DDL. Positive IDs and foreign keys must fit signed SQLite integers. Validate incoming IDs before conversion and prohibit ID collisions.

| Operation | Selection or mutation | Order and postcondition |
|---|---|---|
|Replay or export trades|All transactions without screen filters|occurred_at_utc ASC, id ASC|
|History page|Optional equality on karat and kind. Before cursor accept time less than cursor time or equal with smaller id|occurred_at_utc DESC, id DESC, limit 50|
|Detail|Match one id. Derive historical allocation by ordered replay through that ID|Zero matches yields missingRecord|
|Insert|Bind all fields except id. Use one now for both audit timestamps|Obtain generated id before validating suffix|
|Edit|Update only editable fields, canonical total and updated_at_utc where id matches|Exactly one row. Retain original created_at_utc|
|Delete|Remove exact id after confirmation|Exactly one row. Replay and rollback on invalid suffix|
|Quote insert|Compare with last same-source batch by ordered row content excluding IDs and fetch time|Skip exact repeat and 304. Insert parent and entries together. On same source/time collision with different data reject ambiguous batch|
|Quote selection|Join sets to prices by set_id where fetched_at_utc ≤ evaluation time|Group by set ID before ranking. Never limit individual rows first|
|Snapshots|Delete from minimum old/new affected time inclusive then rebuild from prior state or full replay|Range read by at_utc ascending from inclusive start through now|
|Preferences|Read by allowlisted key. Upsert only validated scalar JSON|Missing optional values use defaults. Corrupt stored values raise typed failure|
|Export|Read transactions, sets by ID, prices by set_id then karat and portable settings|Reference photo under write queue. No snapshots or credentials|
|Restore|Clear dependent tables first per BACKUP_FORMAT. Bind explicit IDs and rebuild|Foreign key check clean and next generated ID above existing maximum|

Validate original input and stored totals against each other, including during restore. Never let destructive SQL or an unchecked external filename originate in a user field. Full replay is the correctness baseline for optimized suffix updates.
