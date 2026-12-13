import 'package:sqflite/sqflite.dart';

import '../../../core/database.dart';
import '../../analytics/data/snapshots.dart';
import '../domain/quote_set.dart';

Future<List<QuoteSet>> loadQuoteSets(
  DatabaseExecutor db, {
  QuoteSource? latestFor,
  int? asOfMs,
}) async {
  final rows = await db.rawQuery(
    '''
 SELECT s.id,s.source,s.fetched_at_utc,p.* FROM quote_sets s
 JOIN gold_prices p ON p.set_id=s.id
 ${latestFor == null ? '' : 'WHERE s.id=(SELECT id FROM quote_sets WHERE source=? ORDER BY fetched_at_utc DESC,id DESC LIMIT 1)'}
 ${asOfMs == null
        ? ''
        : latestFor == null
        ? 'WHERE s.fetched_at_utc<=?'
        : 'AND s.fetched_at_utc<=?'}
 ORDER BY s.fetched_at_utc,s.id,p.karat
 ''',
    [if (latestFor != null) latestFor.name, if (asOfMs != null) asOfMs],
  );
  final result = <QuoteSet>[];
  var index = 0;
  while (index < rows.length) {
    final first = rows[index];
    final prices = <int, Quote>{};
    while (index < rows.length && rows[index]['id'] == first['id']) {
      final row = rows[index++];
      prices[row['karat'] as int] = (
        dealer: row['dealer'] as String?,
        quotedAtMs: row['quoted_at_utc'] as int?,
        buy: row['dealer_buy_piastres_per_gram'] as int?,
        sell: row['dealer_sell_piastres_per_gram'] as int?,
        stale: row['stale'] == 1,
      );
    }
    result.add(
      QuoteSet(
        id: first['id'] as int,
        source: QuoteSource.values.byName(first['source'] as String),
        fetchedAtMs: first['fetched_at_utc'] as int,
        prices: prices,
      ),
    );
  }
  return result;
}

class QuoteRepository {
  QuoteRepository(this.database, {this.allowed = approvedSources});
  final GoldDatabase database;
  final Set<QuoteSource> allowed;

  Future<QuoteSet?> select(int nowMs) async {
    if (allowed.isEmpty) return null;
    final sets = await loadQuoteSets(await database.open(), asOfMs: nowMs);
    return selectQuotes(sets.where((s) => allowed.contains(s.source)), nowMs);
  }

  Future<bool> store(QuoteSet set, {required bool Function() active}) async {
    if (!allowed.contains(set.source) || !active()) return false;
    final db = await database.open();
    return db.transaction((tx) async {
      if (!active()) return false;
      final previous = await loadQuoteSets(tx, latestFor: set.source);
      if (previous.isNotEmpty && previous.single.sameObservation(set))
        return false;
      final id = await tx.insert('quote_sets', {
        'source': set.source.name,
        'fetched_at_utc': set.fetchedAtMs,
      });
      for (final e in set.prices.entries) {
        final q = e.value;
        await tx.insert('gold_prices', {
          'set_id': id,
          'karat': e.key,
          'dealer': q.dealer,
          'quoted_at_utc': q.quotedAtMs,
          'dealer_buy_piastres_per_gram': q.buy,
          'dealer_sell_piastres_per_gram': q.sell,
          'stale': q.stale ? 1 : 0,
        });
      }
      await rebuildSnapshots(tx, fromMs: set.fetchedAtMs, allowed: allowed);
      if (!active()) throw StateError('Refresh canceled');
      return true;
    });
  }
}
