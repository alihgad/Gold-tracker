import '../../ledger/domain/replay.dart';
import '../../prices/domain/quote_set.dart';

typedef Point = ({
  int at,
  int? setId,
  int cost,
  int? amount,
  int realized,
  int? unrealized,
  Freshness status,
  int? expires,
  QuoteSource? source,
});

/// Use fetch time for availability and market time for freshness.
/// Keep one best known-time and unknown-time contender per quality class.
List<Point> deriveTimeline(
  Iterable<Trade> trades,
  Iterable<QuoteSet> observations,
  int nowMs,
) {
  final changes = positionsByTime(trades, nowMs);
  final batches = <int, List<QuoteSet>>{};
  for (final q in observations) {
    if (q.fetchedAtMs <= nowMs) (batches[q.fetchedAtMs] ??= []).add(q);
  }
  final times = {...changes.keys, ...batches.keys}.toList()..sort();
  final candidates = <(bool, bool, bool), QuoteSet>{};
  var positions = <int, Position>{};
  final points = <Point>[];
  for (final time in times) {
    positions = changes[time] ?? positions;
    // A flagged stale set can never replace a still-fresh contender.
    for (final q in batches[time] ?? const <QuoteSet>[]) {
      final key = (
        q.complete,
        q.observedAtMs != null,
        q.prices.values.any((p) => p.stale),
      );
      final old = candidates[key];
      candidates[key] = selectQuotes([?old, q], time)!;
    }
    final batch = selectQuotes(candidates.values, time);
    final status = batch?.freshness(time) ?? Freshness.unavailable;
    final summary = value(positions, batch?.dealerBuys ?? {});
    points.add((
      at: time,
      setId: batch?.id,
      cost: summary.holdings.cost,
      amount: summary.value,
      realized: summary.holdings.realized,
      unrealized: summary.unrealized,
      status: summary.value == null ? Freshness.unavailable : status,
      expires: batch?.observedAtMs == null
          ? null
          : batch!.observedAtMs! + maxAge.inMilliseconds,
      source: batch?.source,
    ));
  }
  return List.unmodifiable(points);
}

bool joinsPrices(Point a, Point b) =>
    a.status == Freshness.fresh &&
    b.status == Freshness.fresh &&
    a.expires != null &&
    b.at <= a.expires! &&
    a.source == b.source;

List<Point> inRange(List<Point> points, DateTime now, int? days) {
  final start = days == null
      ? 0
      : DateTime(
          now.year,
          now.month,
          now.day - days + 1,
        ).millisecondsSinceEpoch;
  return points
      .where((p) => p.at >= start && p.at <= now.millisecondsSinceEpoch)
      .toList();
}
