import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/features/prices/domain/quote_set.dart';

void main() {
  const now = 1000000000000;

  test('selects one whole batch and complete stale beats partial fresh', () {
    final partial = _batch(QuoteSource.daleelak, now, [24], id: 2);
    final completeStale = _batch(
      QuoteSource.qintar,
      now,
      [24, 21, 18],
      id: 1,
      observed: now - maxAge.inMilliseconds - 1,
    );
    expect(selectQuotes([partial, completeStale], now), same(completeStale));
    expect(completeStale.dealerBuys.keys, {24, 21, 18});
  });

  test(
    'freshness expires strictly after two hours and unknown remains unknown',
    () {
      final boundary = _batch(QuoteSource.daleelak, now, [
        24,
      ], observed: now - maxAge.inMilliseconds);
      final after = _batch(QuoteSource.daleelak, now, [
        24,
      ], observed: now - maxAge.inMilliseconds - 1);
      final unknown = _batch(QuoteSource.daleelak, now, [24], observed: null);
      expect(boundary.freshness(now), Freshness.fresh);
      expect(after.freshness(now), Freshness.stale);
      expect(unknown.freshness(now), Freshness.unknown);
    },
  );

  test('same quality ranks newer oldest observation then primary source', () {
    final earlier = _batch(QuoteSource.daleelak, now - 10, [
      24,
      21,
      18,
    ], observed: now - 100);
    final newer = _batch(QuoteSource.qintar, now - 5, [
      24,
      21,
      18,
    ], observed: now - 50);
    expect(selectQuotes([earlier, newer], now), same(newer));
    final tiePrimary = _batch(QuoteSource.daleelak, now - 5, [
      24,
      21,
      18,
    ], observed: now - 50);
    expect(selectQuotes([newer, tiePrimary], now), same(tiePrimary));
  });
}

QuoteSet _batch(
  QuoteSource source,
  int fetchedAt,
  List<int> karats, {
  int? observed = nowObserved,
  int? id,
}) => QuoteSet(
  id: id,
  source: source,
  fetchedAtMs: fetchedAt,
  prices: {
    for (final karat in karats)
      karat: (
        dealer: null,
        quotedAtMs: observed,
        buy: 100,
        sell: 110,
        stale: false,
      ),
  },
);

const nowObserved = 999999999000;
