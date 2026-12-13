import 'package:sqflite/sqflite.dart';

import '../../ledger/data/trade_record.dart';
import '../../ledger/domain/replay.dart';
import '../../prices/domain/quote_set.dart';
import '../../prices/data/quote_repository.dart';
import '../domain/timeline.dart';

/// Caller owns the transaction. Replay includes the history before the edit.
Future<void> rebuildSnapshots(
  DatabaseExecutor tx, {
  int fromMs = 0,
  Iterable<Trade>? trades,
  Set<QuoteSource> allowed = approvedSources,
}) async {
  final records =
      trades ??
      (await tx.query('transactions'))
          .map((row) => TradeRecord.fromRow(row).trade);
  final batches = allowed.isEmpty
      ? const <QuoteSet>[]
      : (await loadQuoteSets(tx)).where((q) => allowed.contains(q.source));
  final all = deriveTimeline(records, batches, 8640000000000000);
  await tx.delete(
    'portfolio_snapshots',
    where: 'at_utc >= ?',
    whereArgs: [fromMs],
  );
  final batch = tx.batch();
  for (final point in all.where((p) => p.at >= fromMs)) {
    batch.insert('portfolio_snapshots', {
      'at_utc': point.at,
      'set_id': point.setId,
      'remaining_cost_piastres': point.cost,
      'estimated_value_piastres': point.amount,
      'realized_piastres': point.realized,
      'unrealized_piastres': point.unrealized,
      'status': point.status.name,
    });
  }
  await batch.commit(noResult: true);
}
