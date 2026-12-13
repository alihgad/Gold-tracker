import '../../analytics/data/snapshots.dart';

import 'package:sqflite/sqflite.dart';

import '../../../core/database.dart';
import '../domain/replay.dart';
import 'trade_record.dart';

typedef LedgerSnapshot = ({
  int revision,
  List<TradeRecord> records,
  Map<int, Position> positions,
});
typedef TradeFilter = ({int? karat, Kind? kind});
typedef TradeCursor = ({int timeMs, int id});

enum TradeConflict { revisionChanged, notFound }

final class TradeRepository {
  TradeRepository(this._database, {required this._nowMs});

  final GoldDatabase _database;
  final int Function() _nowMs;
  int _revision = 0;
  Future<void> _tail = Future.value();

  bool _retired = false;

  /// A preview cannot overwrite a trade queued before confirmation.
  /// Any later operations holding this obsolete repository must retry.
  Future<T> replace<T>(int expectedRevision, Future<T> Function() operation) =>
      _serialize(() async {
        if (expectedRevision != _revision) throw TradeConflict.revisionChanged;
        final result = await operation();
        _retired = true;
        return result;
      });

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final result = _tail.then<T>((_) {
      if (_retired) throw TradeConflict.revisionChanged;
      return operation();
    });
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<LedgerSnapshot> load() => _read((db, now) async {
    final records = await _records(db);
    return _snapshot(records, now, _revision);
  });

  Future<List<TradeRecord>> history({
    TradeFilter? filter,
    TradeCursor? before,
    int limit = 50,
  }) {
    RangeError.checkValueInInterval(limit, 1, 50, 'limit');
    final where = <String>[];
    final args = <Object>[];
    if (filter?.kind case final kind?) {
      where.add('kind = ?');
      args.add(kind.name);
    }
    if (filter?.karat case final karat?) {
      where.add('karat = ?');
      args.add(karat);
    }
    if (before != null) {
      where.add('(occurred_at_utc < ? OR (occurred_at_utc = ? AND id < ?))');
      args.addAll([before.timeMs, before.timeMs, before.id]);
    }
    return _read((db, now) async {
      final rows = await db.query(
        'transactions',
        columns: tradeColumns,
        where: where.isEmpty ? null : where.join(' AND '),
        whereArgs: args,
        orderBy: 'occurred_at_utc DESC, id DESC',
        limit: limit,
      );
      return List.unmodifiable(
        rows.map((row) {
          final record = TradeRecord.fromRow(row);
          if (record.trade.timeMs > now) throw const FormatException();
          return record;
        }),
      );
    });
  }

  Future<({TradeRecord record, TradeEffect effect})> detail(int id) => _read(
    (db, now) => db.transaction((txn) async {
      final row = await _record(txn, id);
      final records = await _records(txn);
      final trade = row.trade;
      final effect = preview(
        records.map((record) => record.trade).toList(),
        Mutation.edit(id, (
          timeMs: trade.timeMs,
          kind: trade.kind,
          karat: trade.karat,
          mg: trade.mg,
          input: trade.input,
          mode: trade.mode,
        )),
        now,
      ).effect!;
      return (record: row, effect: effect);
    }),
  );

  Future<T> _read<T>(Future<T> Function(Database, int) operation) =>
      _serialize(() async {
        final db = await _database.open();
        try {
          return await operation(db, _nowMs());
        } on TradeConflict {
          rethrow;
        } catch (_) {
          throw StorageFailure.readFailed;
        }
      });

  Future<LedgerSnapshot> apply(
    Mutation change, {
    required int expectedRevision,
  }) => _serialize(() async {
    if (expectedRevision != _revision) throw TradeConflict.revisionChanged;
    final db = await _database.open();
    final now = _nowMs();
    final LedgerSnapshot committed;
    try {
      committed = await db.transaction((txn) async {
        final affectedFrom = await _write(txn, change, now);
        final snapshot = _snapshot(await _records(txn), now, _revision + 1);
        await rebuildSnapshots(
          txn,
          fromMs: affectedFrom,
          trades: snapshot.records.map((r) => r.trade),
        );
        return snapshot;
      });
    } on DatabaseException catch (error) {
      if (error.isOpenFailedError()) throw StorageFailure.openFailed;
      // SQLITE_FULL has primary code 13, also the low byte of extended codes.
      if (((error.getResultCode() ?? 0) & 0xff) == 13) {
        throw StorageFailure.diskFull;
      }
      throw StorageFailure.writeFailed;
    } on FormatException {
      throw StorageFailure.readFailed;
    }
    _revision = committed.revision;
    return committed;
  });

  Future<int> _write(Transaction txn, Mutation change, int now) async {
    switch (change) {
      case AddTrade(:final draft, :final note):
        await txn.insert('transactions', {
          ...encodeTrade(draft, note, now),
          'created_at_utc': now,
        });
        return draft.timeMs;
      case EditTrade(:final id, :final draft, :final note):
        final original = await _record(txn, id);
        final count = await txn.update(
          'transactions',
          encodeTrade(draft, note, now),
          where: 'id = ?',
          whereArgs: [id],
        );
        if (count != 1) throw TradeConflict.notFound;
        return draft.timeMs < original.trade.timeMs
            ? draft.timeMs
            : original.trade.timeMs;
      case RemoveTrade(:final id):
        final original = await _record(txn, id);
        final count = await txn.delete(
          'transactions',
          where: 'id = ?',
          whereArgs: [id],
        );
        if (count != 1) throw TradeConflict.notFound;
        return original.trade.timeMs;
    }
  }

  Future<TradeRecord> _record(DatabaseExecutor db, int id) async {
    if (id <= 0) throw TradeConflict.notFound;
    final rows = await db.query(
      'transactions',
      columns: tradeColumns,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) throw TradeConflict.notFound;
    return TradeRecord.fromRow(rows.single);
  }

  Future<List<TradeRecord>> _records(DatabaseExecutor db) async {
    final rows = await db.query(
      'transactions',
      columns: tradeColumns,
      orderBy: 'occurred_at_utc ASC, id ASC',
    );
    return List.unmodifiable(rows.map(TradeRecord.fromRow));
  }

  LedgerSnapshot _snapshot(List<TradeRecord> records, int now, int revision) =>
      (
        revision: revision,
        records: records,
        positions: replay(records.map((record) => record.trade), nowMs: now),
      );
}
