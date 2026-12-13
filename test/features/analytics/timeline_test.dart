import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/features/analytics/domain/timeline.dart';
import 'package:gold_tracker/features/ledger/domain/replay.dart';
import 'package:gold_tracker/features/prices/domain/quote_set.dart';

void main() {
  test('trade events before first quote stay unvalued; quote begins value at fetch time', () {
    const time = 1000000;
    final trade = Trade(
      time + 1,
      time,
      Kind.buy,
      24,
      1000,
      100000,
      InputMode.total,
    );
    final quote = _quote(time + 10, 50000);
    final result = deriveTimeline([trade], [quote], time + 20);

    expect(result.map((point) => point.at), [time, time + 10]);
    expect(result.first.amount, isNull);
    expect(result.last.amount, 50000);
    expect(result.last.unrealized, -50000);
  });

  test('same-time trades become one point after stable ID replay', () {
    const time = 2000000;
    final buy = Trade(
      time + 1,
      time,
      Kind.buy,
      24,
      1000,
      100000,
      InputMode.total,
    );
    final sale = Trade(
      time + 2,
      time,
      Kind.sell,
      24,
      500,
      60000,
      InputMode.total,
    );
    final result = deriveTimeline(
      [sale, buy],
      [_quote(time + 1, 50000)],
      time + 5,
    );

    expect(result.map((point) => point.at), [time, time + 1]);
    expect(result.first.realized, 10000);
    expect(result.last.realized, 10000);
    expect(result.last.amount, 25000);
    expect(result.last.unrealized, -25000);
  });

  test(
    'fresh chart connection requires an unexpired same-source quote path',
    () {
      const start = 3000000;
      final expiredAt = start + maxAge.inMilliseconds + 1;
      final trade = Trade(
        expiredAt,
        expiredAt,
        Kind.buy,
        24,
        1000,
        100000,
        InputMode.total,
      );
      final result = deriveTimeline(
        [trade],
        [_quote(start, 50000)],
        expiredAt + 1,
      );
      expect(result.map((point) => point.status), [
        Freshness.fresh,
        Freshness.stale,
      ]);
      expect(joinsPrices(result.first, result.last), isFalse);

      final near = deriveTimeline([], [
        _quote(start, 50000),
        _quote(start + 1000, 51000),
      ], start + 2000);
      expect(joinsPrices(near.first, near.last), isTrue);
    },
  );

  test(
    'range boundaries include local calendar start and current instant only',
    () {
      final now = DateTime(2026, 12, 14, 12);
      final start = DateTime(2026, 12, 8);
      final points = [
        _timelinePoint(
          start
              .subtract(const Duration(milliseconds: 1))
              .millisecondsSinceEpoch,
        ),
        _timelinePoint(start.millisecondsSinceEpoch),
        _timelinePoint(now.millisecondsSinceEpoch),
        _timelinePoint(
          now.add(const Duration(milliseconds: 1)).millisecondsSinceEpoch,
        ),
      ];
      expect(inRange(points, now, 7).map((point) => point.at), [
        start.millisecondsSinceEpoch,
        now.millisecondsSinceEpoch,
      ]);
    },
  );
}

QuoteSet _quote(
  int fetchedAt,
  int buy, {
  QuoteSource source = QuoteSource.daleelak,
}) => QuoteSet(
  source: source,
  fetchedAtMs: fetchedAt,
  prices: {
    24: (
      dealer: 'Dealer',
      quotedAtMs: fetchedAt,
      buy: buy,
      sell: buy + 100,
      stale: false,
    ),
  },
);

Point _timelinePoint(int at) => (
  at: at,
  setId: null,
  cost: 0,
  amount: null,
  realized: 0,
  unrealized: null,
  status: Freshness.unavailable,
  expires: null,
  source: null,
);
