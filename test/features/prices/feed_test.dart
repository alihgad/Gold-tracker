import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/features/prices/domain/quote_set.dart';
import 'package:gold_tracker/features/prices/data/feed.dart';

void main() {
  test('disabled network, primary quota and fallback cooldown', () async {
    int now = 0;
    final seen = <QuoteSource>[];
    final cycle = RefreshCycle((source, tag) async {
      seen.add(source);
      if (source == QuoteSource.daleelak)
        throw const QuotaExceeded(Duration(minutes: 7));
      throw TimeoutException('timeout');
    }, () => now);
    Future<QuoteFailure?> run(Set<QuoteSource> allowed) =>
        cycle.run(allowed, (_) async => fail('no write'), () => true);
    await run({});
    expect(seen, isEmpty);
    final both = QuoteSource.values.toSet();
    expect(await run(both), QuoteFailure.timeout);
    expect(seen, QuoteSource.values);
    now = 59999;
    await run(both);
    expect(seen.length, 2);
    now = 60000;
    await run(both);
    expect(seen.last, QuoteSource.qintar);
    now = 420000;
    await run(both);
    expect(seen.where((v) => v == QuoteSource.daleelak).length, 2);
  });
  test(
    '304 reuses only validated content, active generation controls storage',
    () async {
      int now = 0, calls = 0, writes = 0;
      bool active = true;
      final cycle = RefreshCycle((source, tag) async {
        calls++;
        if (calls == 1) {
          expect(tag, isNull);
          return (
            batch: QuoteSet(
              source: source,
              fetchedAtMs: 0,
              prices: {
                for (final k in [18, 21, 24])
                  k: (
                    dealer: 'test',
                    buy: 123,
                    sell: 127,
                    quotedAtMs: 0,
                    stale: false,
                  ),
              },
            ),
            etag: 'v1',
            cooldown: null,
          );
        }
        expect(tag, 'v1');
        return (batch: null, etag: tag, cooldown: null);
      }, () => now);
      Future<void> run() async {
        await cycle.run({QuoteSource.daleelak}, (q) async {
          writes++;
        }, () => active);
      }

      await run();
      await run();
      expect(calls, 1);
      now = 300000;
      await run();
      expect(calls, 2);
      expect(writes, 1);
      active = false;
      now = 600000;
      await run();
      expect(calls, 2);
    },
  );
  test('retry deadlines accept both seconds and HTTP date', () {
    expect(parseDelay('60', DateTime.utc(2026)), const Duration(minutes: 1));
    expect(
      parseDelay('Thu, 01 Jan 2026 00:02:00 GMT', DateTime.utc(2026)),
      const Duration(minutes: 2),
    );
  });
}
