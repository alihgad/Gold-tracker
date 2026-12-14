import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/prices/data/quote_repository.dart';
import 'package:gold_tracker/features/prices/domain/quote_set.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  test(
    'unapproved Qintar cannot select or store and leaves cache untouched',
    () async {
      final dir = await Directory.systemTemp.createTemp('gold-quotes-');
      final db = GoldDatabase(
        factory: databaseFactoryFfi,
        path: '${dir.path}/quotes.db',
      );
      try {
        final repo = QuoteRepository(db);
        final set = _set(1_800_000_000_000, source: QuoteSource.qintar);
        expect(await repo.select(set.fetchedAtMs), isNull);
        expect(await repo.store(set, active: () => true), isFalse);
        final native = await db.open();
        expect(await native.query('quote_sets'), isEmpty);
      } finally {
        await db.close();
        await dir.delete(recursive: true);
      }
    },
  );

  test('approved repository writes a coherent batch and snapshot in one transaction', () async {
    final dir = await Directory.systemTemp.createTemp('gold-quotes-');
    final db = GoldDatabase(
      factory: databaseFactoryFfi,
      path: '${dir.path}/quotes.db',
    );
    try {
      final repo = QuoteRepository(db, allowed: {QuoteSource.daleelak});
      final set = _set(1_800_000_000_000);
      expect(await repo.store(set, active: () => true), isTrue);
      final stored = await repo.select(set.fetchedAtMs);
      expect(stored?.source, QuoteSource.daleelak);
      expect(stored?.dealerBuys, {24: 682268, 21: 592240, 18: 506150});
      final native = await db.open();
      expect((await native.query('gold_prices')).length, 3);
      expect((await native.query('portfolio_snapshots')).length, 1);
      // An identical batch is already durable, so callers may retain its ETag.
      expect(await repo.store(set, active: () => true), isTrue);
      expect((await native.query('quote_sets')).length, 1);
    } finally {
      await db.close();
      await dir.delete(recursive: true);
    }
  });

  test(
    'failed commit after batch insert rolls back quote and derived snapshot',
    () async {
      final dir = await Directory.systemTemp.createTemp('gold-quotes-');
      final db = GoldDatabase(
        factory: databaseFactoryFfi,
        path: '${dir.path}/quotes.db',
      );
      try {
        final native = await db.open();
        await native.execute(
          'CREATE TRIGGER reject_price BEFORE INSERT ON gold_prices BEGIN SELECT RAISE(ABORT, "injected"); END',
        );
        final repo = QuoteRepository(db, allowed: {QuoteSource.daleelak});
        await expectLater(
          repo.store(_set(1_800_000_000_000), active: () => true),
          throwsA(anything),
        );
        expect(await native.query('quote_sets'), isEmpty);
        expect(await native.query('portfolio_snapshots'), isEmpty);
      } finally {
        await db.close();
        await dir.delete(recursive: true);
      }
    },
  );
}

QuoteSet _set(int at, {QuoteSource source = QuoteSource.daleelak}) => QuoteSet(
  source: source,
  fetchedAtMs: at,
  prices: {
    24: (dealer: 'A', quotedAtMs: at, buy: 682268, sell: 689000, stale: false),
    21: (dealer: 'B', quotedAtMs: at, buy: 592240, sell: 598430, stale: false),
    18: (dealer: 'C', quotedAtMs: at, buy: 506150, sell: 510425, stale: false),
  },
);
