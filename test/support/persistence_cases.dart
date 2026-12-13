import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/ledger/application/ledger_controller.dart';
import 'package:gold_tracker/features/ledger/data/trade_repository.dart';
import 'package:gold_tracker/features/ledger/domain/replay.dart';
import 'package:sqflite/sqflite.dart';

const tradeTime = 1700000000123;

TradeDraft draft({
  Kind kind = Kind.buy,
  int karat = 24,
  int mg = 1000,
  int input = 650000,
  InputMode mode = InputMode.total,
  int time = tradeTime,
}) =>
    (timeMs: time, kind: kind, karat: karat, mg: mg, input: input, mode: mode);

void persistenceCases(
  DatabaseFactory factory, {
  void Function(String, Future<void> Function())? register,
}) {
  final test = register ?? _unitTest;
  late Directory directory;
  late String path;
  late GoldDatabase database;
  late TradeRepository repository;
  late int now;

  void newSession() {
    database = GoldDatabase(factory: factory, path: path);
    repository = TradeRepository(database, nowMs: () => now);
  }

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('gold_ledger_');
    path = '${directory.path}/ledger.db';
    now = tradeTime + 20;
    newSession();
  });

  tearDown(() async {
    await database.close();
    await directory.delete(recursive: true);
  });

  Future<LedgerSnapshot> reopen() async {
    await database.close();
    newSession();
    return repository.load();
  }

  Future<Map<String, Object>> storedRows() async {
    final db = await database.open();
    return {
      for (final table in [
        'transactions',
        'portfolio_snapshots',
        'quote_sets',
        'gold_prices',
        'settings',
        'sqlite_sequence',
      ])
        table: await db.query(table, orderBy: 'rowid'),
    };
  }

  Future<void> seedSnapshots({
    required List<int> expectedAutomaticTimes,
  }) async {
    final db = await database.open();
    final generated = await db.query('portfolio_snapshots', orderBy: 'at_utc');
    expect(
      generated.map((row) => row['at_utc']),
      expectedAutomaticTimes,
      reason: 'committed trades must create snapshots before fixture rows are seeded',
    );
    for (final instant in [tradeTime - 1, tradeTime, tradeTime + 3]) {
      final values = {
        'at_utc': instant,
        'remaining_cost_piastres': 1,
        'realized_piastres': 0,
        'status': 'unavailable',
      };
      final updated = await db.update(
        'portfolio_snapshots',
        values,
        where: 'at_utc = ?',
        whereArgs: [instant],
      );
      if (updated == 0) await db.insert('portfolio_snapshots', values);
    }
  }

  test(
    'providers publish committed history and reload totals in a new session',
    () async {
      ProviderContainer openContainer() => ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(database),
          clockProvider.overrideWithValue(() => now),
        ],
      );
      final first = openContainer();
      try {
        expect((await first.read(ledgerProvider.future)).records, isEmpty);
        final controller = first.read(ledgerProvider.notifier);
        final state = await controller.apply(
          Mutation.add(draft()),
          expectedRevision: 0,
        );
        await expectLater(
          controller.apply(
            Mutation.add(draft(kind: Kind.sell, mg: 2000)),
            expectedRevision: 1,
          ),
          throwsA(isA<Oversell>()),
        );
        expect(first.read(ledgerProvider).requireValue, same(state));
        expect(
          first.read(portfolioProvider).requireValue.holdings.cost,
          650000,
        );
      } finally {
        first.dispose();
      }
      await reopen();
      final second = openContainer();
      try {
        final loaded = await second.read(ledgerProvider.future);
        expect(loaded.revision, 0);
        expect(loaded.records.single.trade.id, 1);
        final totals = second.read(portfolioProvider).requireValue;
        expect(totals.holdings.mg, 1000);
        expect(totals.holdings.cost, 650000);
        expect(totals.value, isNull);
      } finally {
        second.dispose();
      }
    },
  );

  test('creates v1 once and enables foreign keys on each open', () async {
    final first = await database.open();
    expect(await first.getVersion(), 1);
    final tables = await first.query(
      'sqlite_master',
      columns: ['name'],
      where: "type IN ('table', 'index')",
    );
    expect(
      tables.map((row) => row['name']),
      containsAll([
        'transactions',
        'replay_order',
        'quote_sets',
        'gold_prices',
        'portfolio_snapshots',
        'settings',
      ]),
    );
    await first.insert('settings', {'key': 'locale', 'value': '"ar"'});
    await reopen();
    final second = await database.open();
    expect(await second.getVersion(), 1);
    expect(await second.query('settings'), [
      {'key': 'locale', 'value': '"ar"'},
    ]);
    expect(await second.rawQuery('PRAGMA foreign_keys'), [
      {'foreign_keys': 1},
    ]);
    await expectLater(
      second.insert('gold_prices', {
        'set_id': 42,
        'karat': 24,
        'dealer_buy_piastres_per_gram': 1,
        'stale': 0,
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('successfully retries a failed database open', () async {
    final blockedPath = await Directory(path).create();
    await expectLater(database.open(), throwsA(StorageFailure.openFailed));
    await blockedPath.delete();
    expect((await repository.load()).records, isEmpty);
  });

  test('refuses downgrade and preserves the version and every row', () async {
    await repository.apply(Mutation.add(draft()), expectedRevision: 0);
    final baseline = await storedRows();
    await (await database.open()).setVersion(2);
    await database.close();
    await expectLater(database.open(), throwsA(StorageFailure.migrationFailed));
    await expectLater(database.open(), throwsA(StorageFailure.migrationFailed));
    final raw = await factory.openDatabase(path);
    try {
      expect(await raw.getVersion(), 2);
      for (final table in baseline.keys) {
        expect(await raw.query(table, orderBy: 'rowid'), baseline[table]);
      }
    } finally {
      await raw.close();
    }
  });

  test(
    'round trips UTC ties, modes, Unicode notes, history and detail',
    () async {
      final first = await repository.apply(
        Mutation.add(draft(mg: 3000, input: 10000), note: '   '),
        expectedRevision: 0,
      );
      final original = first.records.single;
      final second = await repository.apply(
        Mutation.add(
          draft(karat: 21, mode: InputMode.perGram),
          note: ' شراء ذهب ',
        ),
        expectedRevision: 1,
      );
      expect(second.records.map((record) => record.trade.id), [1, 2]);
      final sale = await repository.apply(
        Mutation.add(draft(kind: Kind.sell, input: 5000)),
        expectedRevision: 2,
      );
      expect(sale.positions[24]!.cost, 6667);
      final detail = await repository.detail(3);
      expect(detail.effect.allocatedCost, 3333);
      expect(detail.effect.saleDelta, 1667);
      final latest = await repository.history(limit: 1);
      expect(latest.single.trade.id, 3);
      final page = await repository.history(
        filter: (karat: null, kind: Kind.buy),
        before: (timeMs: tradeTime, id: 3),
      );
      expect(page.map((record) => record.trade.id), [2, 1]);
      final filtered = await repository.history(
        filter: (karat: 21, kind: null),
      );
      expect(filtered.single.note, 'شراء ذهب');
      now++;
      final edited = await repository.apply(
        Mutation.edit(
          original.trade.id,
          draft(mg: 3000, input: 11000, time: tradeTime - 1),
          note: 'تعديل',
        ),
        expectedRevision: 3,
      );
      expect(edited.records.first.createdAtMs, original.createdAtMs);
      expect(edited.records.first.updatedAtMs, now);
      expect(edited.records.first.note, 'تعديل');
      final reloaded = await reopen();
      expect(reloaded.revision, 0);
      expect(reloaded.positions, edited.positions);
      expect(reloaded.records[0].trade.total, 11000);
      expect(reloaded.records[0].trade.mode, InputMode.total);
      expect(reloaded.records[1].trade.mode, InputMode.perGram);
      expect(
        reloaded.records[1].occurredAt,
        DateTime.fromMillisecondsSinceEpoch(tradeTime, isUtc: true),
      );
      expect(reloaded.records[1].occurredAt.isUtc, isTrue);
      expect(reloaded.records[2].note, isNull);
    },
  );

  test(
    'detects a stored total that disagrees with the original input',
    () async {
      await repository.apply(
        Mutation.add(draft(mode: InputMode.perGram)),
        expectedRevision: 0,
      );
      await (await database.open()).update('transactions', {
        'total_piastres': 1,
      });
      await expectLater(repository.load(), throwsA(StorageFailure.readFailed));
      await expectLater(
        repository.history(),
        throwsA(StorageFailure.readFailed),
      );
    },
  );

  test(
    'serializes two sales for the last gram and replays a fresh retry',
    () async {
      await repository.apply(Mutation.add(draft()), expectedRevision: 0);
      final sell = Mutation.add(draft(kind: Kind.sell, time: tradeTime + 1));
      final first = repository.apply(sell, expectedRevision: 1);
      final second = repository.apply(sell, expectedRevision: 1);
      final rejected = expectLater(
        second,
        throwsA(TradeConflict.revisionChanged),
      );
      final committed = await first;
      await rejected;
      await expectLater(
        repository.apply(sell, expectedRevision: 2),
        throwsA(isA<Oversell>()),
      );
      expect((await repository.load()).revision, 2);
      expect(committed.positions[24]!.mg, 0);
      final reopened = await reopen();
      expect(reopened.records.length, 2);
      expect(reopened.positions, committed.positions);
    },
  );

  for (final operation in ['edit', 'delete', 'write failure']) {
    test(
      'rolls back $operation and preserves every stored row after reopen',
      () async {
        final initial = await repository.apply(
          Mutation.add(draft()),
          expectedRevision: 0,
        );
        final id = initial.records.single.trade.id;
        final baseline = await repository.apply(
          Mutation.add(draft(kind: Kind.sell, time: tradeTime + 1)),
          expectedRevision: 1,
        );
        await seedSnapshots(expectedAutomaticTimes: [tradeTime, tradeTime + 1]);
        final storedBefore = await storedRows();
        final Mutation change;
        final Matcher error;
        switch (operation) {
          case 'edit':
            change = Mutation.edit(id, draft(time: tradeTime + 2));
            error = isA<Oversell>().having((e) => e.tradeId, 'trade ID', 2);
          case 'delete':
            change = Mutation.remove(id);
            error = isA<Oversell>().having((e) => e.tradeId, 'trade ID', 2);
          default:
            final db = await database.open();
            await db.execute("""
CREATE TRIGGER fail_after_snapshot_delete
AFTER DELETE ON portfolio_snapshots
BEGIN SELECT RAISE(FAIL, 'test write failure'); END
""");
            change = Mutation.edit(id, draft(input: 700000));
            error = equals(StorageFailure.writeFailed);
        }
        await expectLater(
          repository.apply(change, expectedRevision: 2),
          throwsA(error),
        );
        expect((await repository.load()).revision, baseline.revision);
        final reopened = await reopen();
        expect(reopened.positions, baseline.positions);
        expect(await storedRows(), storedBefore);
      },
    );
  }

  test(
    'validates before binding and only invalidates affected snapshots',
    () async {
      final record = await repository.apply(
        Mutation.add(draft()),
        expectedRevision: 0,
      );
      await seedSnapshots(expectedAutomaticTimes: [tradeTime]);
      final before = await storedRows();
      for (final mutation in [
        Mutation.add(draft(time: now + 1)),
        Mutation.add(draft(mg: 0)),
        Mutation.add(draft(), note: '𓁶' * 501),
      ]) {
        await expectLater(
          repository.apply(mutation, expectedRevision: 1),
          throwsArgumentError,
        );
      }
      expect(await storedRows(), before);
      final committed = await repository.apply(
        Mutation.edit(
          record.records.single.trade.id,
          draft(time: tradeTime + 3),
        ),
        expectedRevision: 1,
      );
      expect(committed.revision, 2);
      final snapshots = await (await database.open()).query(
        'portfolio_snapshots',
      );
      expect(snapshots.map((row) => row['at_utc']), [
        tradeTime - 1,
        tradeTime + 3,
      ]);
      await repository.apply(Mutation.remove(1), expectedRevision: 2);
      final replacement = await repository.apply(
        Mutation.add(draft()),
        expectedRevision: 3,
      );
      expect(replacement.records.single.trade.id, greaterThan(1));
    },
  );
}

void _unitTest(String description, Future<void> Function() body) =>
    test(description, body);
