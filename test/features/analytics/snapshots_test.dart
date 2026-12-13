import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/analytics/data/snapshots.dart';
import 'package:gold_tracker/features/analytics/domain/timeline.dart';
import 'package:gold_tracker/features/ledger/data/trade_record.dart';
import 'package:gold_tracker/features/ledger/domain/replay.dart';
import 'package:gold_tracker/features/prices/data/quote_repository.dart';
import 'package:gold_tracker/features/prices/domain/quote_set.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  test('historical replacement and deletion snapshots equal a full timeline replay', () async {
    final dir = await Directory.systemTemp.createTemp('gold-analytics-');
    final database = GoldDatabase(
      factory: databaseFactoryFfi,
      path: '${dir.path}/analytics.db',
    );
    const source = QuoteSource.daleelak;
    const purchaseAt = 900000;
    const quoteAt = 1000000;
    const saleAt = 1200000;
    final allowed = {source};
    try {
      final db = await database.open();
      final bought = await db.insert('transactions', {
        ..._trade(time: purchaseAt, total: 100000, kind: Kind.buy),
        'id': 1,
        'created_at_utc': purchaseAt,
      });
      expect(bought, 1);
      final quote = QuoteSet(
        source: source,
        fetchedAtMs: quoteAt,
        prices: {
          24: (
            dealer: 'Test dealer',
            quotedAtMs: quoteAt,
            buy: 50000,
            sell: 51000,
            stale: false,
          ),
        },
      );
      final quotes = QuoteRepository(database, allowed: allowed);
      expect(await quotes.store(quote, active: () => true), isTrue);

      await db.insert('transactions', {
        ..._trade(time: saleAt, total: 60000, kind: Kind.sell, mg: 500),
        'id': 2,
        'created_at_utc': saleAt,
      });
      var trades = await _trades(db);
      await db.transaction(
        (tx) => rebuildSnapshots(
          tx,
          fromMs: purchaseAt,
          trades: trades,
          allowed: allowed,
        ),
      );
      _expectMatchesReplay(
        await _snapshotRows(db),
        deriveTimeline(trades, [quote], 8640000000000000),
      );

      await db.update(
        'transactions',
        {'total_piastres': 70000, 'input_price_piastres': 70000},
        where: 'id = ?',
        whereArgs: [2],
      );
      trades = await _trades(db);
      await db.transaction(
        (tx) => rebuildSnapshots(
          tx,
          fromMs: saleAt,
          trades: trades,
          allowed: allowed,
        ),
      );
      _expectMatchesReplay(
        await _snapshotRows(db),
        deriveTimeline(trades, [quote], 8640000000000000),
      );

      await db.delete('transactions', where: 'id = ?', whereArgs: [2]);
      trades = await _trades(db);
      await db.transaction(
        (tx) => rebuildSnapshots(
          tx,
          fromMs: saleAt,
          trades: trades,
          allowed: allowed,
        ),
      );
      final beforeFailure = await _snapshotRows(db);
      _expectMatchesReplay(
        beforeFailure,
        deriveTimeline(trades, [quote], 8640000000000000),
      );

      await db.execute(
        'CREATE TRIGGER reject_analytics_snapshot BEFORE INSERT ON portfolio_snapshots BEGIN SELECT RAISE(ABORT, "injected"); END',
      );
      await expectLater(
        db.transaction((tx) async {
          await tx.update(
            'transactions',
            {'total_piastres': 110000, 'input_price_piastres': 110000},
            where: 'id = ?',
            whereArgs: [1],
          );
          final proposed = await _trades(tx);
          await rebuildSnapshots(
            tx,
            fromMs: purchaseAt,
            trades: proposed,
            allowed: allowed,
          );
        }),
        throwsA(anything),
      );
      expect((await _trades(db)).single.total, 100000);
      expect(await _snapshotRows(db), beforeFailure);
    } finally {
      await database.close();
      await dir.delete(recursive: true);
    }
  });
}

Map<String, Object?> _trade({
  required int time,
  required int total,
  required Kind kind,
  int mg = 1000,
}) => {
  ...encodeTrade(
    (
      timeMs: time,
      kind: kind,
      karat: 24,
      mg: mg,
      input: total,
      mode: InputMode.total,
    ),
    null,
    time,
  ),
};

Future<List<Trade>> _trades(dynamic db) async => (await db.query(
  'transactions',
  orderBy: 'occurred_at_utc,id',
)).map<Trade>((row) => TradeRecord.fromRow(row).trade).toList();

Future<List<Map<String, Object?>>> _snapshotRows(dynamic db) =>
    db.query('portfolio_snapshots', orderBy: 'at_utc');

void _expectMatchesReplay(List<Map<String, Object?>> rows, List<Point> points) {
  expect(rows.length, points.length);
  for (var i = 0; i < points.length; i++) {
    final point = points[i];
    final row = rows[i];
    expect(row['at_utc'], point.at);
    expect(row['remaining_cost_piastres'], point.cost);
    expect(row['estimated_value_piastres'], point.amount);
    expect(row['realized_piastres'], point.realized);
    expect(row['unrealized_piastres'], point.unrealized);
    expect(row['status'], point.status.name);
  }
}
