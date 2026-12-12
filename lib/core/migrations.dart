import 'package:sqflite/sqflite.dart';

const schemaVersion = 1;

Future<void> createSchema(Database db, int version) async {
  await db.execute('''
CREATE TABLE transactions (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 kind TEXT NOT NULL CHECK(kind IN ('buy','sell')),
 karat INTEGER NOT NULL CHECK(karat IN (18,21,24)),
 weight_mg INTEGER NOT NULL CHECK(weight_mg BETWEEN 1 AND 9007199254740991),
 total_piastres INTEGER NOT NULL CHECK(total_piastres BETWEEN 1 AND 9007199254740991),
 input_mode TEXT NOT NULL CHECK(input_mode IN ('per_gram','total')),
 input_price_piastres INTEGER NOT NULL CHECK(input_price_piastres BETWEEN 1 AND 9007199254740991),
 occurred_at_utc INTEGER NOT NULL,
 note TEXT CHECK(length(note)<=500),
 created_at_utc INTEGER NOT NULL,
 updated_at_utc INTEGER NOT NULL,
 CHECK(input_mode!='total' OR input_price_piastres=total_piastres)
)
''');
  await db.execute(
    'CREATE INDEX replay_order ON transactions(karat,occurred_at_utc,id)',
  );
  await db.execute('''
CREATE TABLE quote_sets (
 id INTEGER PRIMARY KEY, source TEXT NOT NULL, fetched_at_utc INTEGER NOT NULL,
 UNIQUE(source,fetched_at_utc)
)
''');
  await db.execute('''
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
)
''');
  await db.execute('''
CREATE TABLE portfolio_snapshots (
 at_utc INTEGER PRIMARY KEY, set_id INTEGER REFERENCES quote_sets(id),
 remaining_cost_piastres INTEGER NOT NULL, estimated_value_piastres INTEGER,
 realized_piastres INTEGER NOT NULL, unrealized_piastres INTEGER,
 status TEXT NOT NULL CHECK(status IN ('fresh','stale','unknown','unavailable'))
)
''');
  await db.execute(
    'CREATE TABLE settings (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL)',
  );
}

Never rejectVersionChange(Database db, int oldVersion, int newVersion) {
  throw const UnsupportedSchemaVersion();
}

final class UnsupportedSchemaVersion implements Exception {
  const UnsupportedSchemaVersion();
}
