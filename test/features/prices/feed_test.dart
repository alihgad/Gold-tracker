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
      if (source == QuoteSource.daleelak) {
        throw const QuotaExceeded(Duration(minutes: 7));
      }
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
          return true;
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

  test('primary timeout falls back to a fresh complete quote set', () async {
    var now = 1000000;
    final seen = <QuoteSource>[];
    final saved = <QuoteSet>[];
    final cycle = RefreshCycle((source, tag) async {
      seen.add(source);
      if (source == QuoteSource.daleelak) throw TimeoutException('synthetic');
      return (batch: _complete(source, now, now), etag: 'q1', cooldown: null);
    }, () => now);

    final failure = await cycle.run(QuoteSource.values.toSet(), (batch) async {
      saved.add(batch);
      return true;
    }, () => true);

    expect(failure, isNull);
    expect(seen, QuoteSource.values);
    expect(saved.single.source, QuoteSource.qintar);
    expect(saved.single.freshness(now), Freshness.fresh);
  });

  test(
    'Qintar is not polled more than once per hour after a success',
    () async {
      var now = 0;
      var calls = 0;
      final cycle = RefreshCycle((source, _) async {
        calls++;
        return (batch: _complete(source, now, now), etag: null, cooldown: null);
      }, () => now);

      await cycle.run({QuoteSource.qintar}, (_) async => true, () => true);
      now = const Duration(minutes: 59).inMilliseconds;
      await cycle.run({QuoteSource.qintar}, (_) async => true, () => true);
      expect(calls, 1);
      now = const Duration(hours: 1).inMilliseconds;
      await cycle.run({QuoteSource.qintar}, (_) async => true, () => true);
      expect(calls, 2);
    },
  );

  test(
    'stale primary quote falls through and fresh fallback wins by batch',
    () async {
      const now = 900000000000;
      final saved = <QuoteSet>[];
      final cycle = RefreshCycle((source, tag) async {
        final quote = source == QuoteSource.daleelak
            ? _complete(source, now, now - maxAge.inMilliseconds - 1)
            : _complete(source, now, now);
        return (batch: quote, etag: '${source.name}-etag', cooldown: null);
      }, () => now);

      await cycle.run(QuoteSource.values.toSet(), (batch) async {
        saved.add(batch);
        return true;
      }, () => true);

      expect(saved.map((batch) => batch.source), QuoteSource.values);
      expect(selectQuotes(saved, now)?.source, QuoteSource.qintar);
    },
  );

  test('an ETag is not retained when its response was not persisted', () async {
    var now = 0;
    var calls = 0;
    final cycle = RefreshCycle((source, tag) async {
      calls++;
      expect(
        tag,
        isNull,
        reason: 'an unpersisted response has no cache validator',
      );
      return (
        batch: _complete(source, now, now),
        etag: 'v$calls',
        cooldown: null,
      );
    }, () => now);

    final firstFailure = await cycle.run(
      {QuoteSource.daleelak},
      (_) async => false,
      () => true,
    );
    expect(firstFailure, QuoteFailure.offline);
    now = 60000;
    final retry = await cycle.run(
      {QuoteSource.daleelak},
      (_) async => true,
      () => true,
    );

    expect(retry, isNull);
    expect(calls, 2);
  });
}

QuoteSet _complete(QuoteSource source, int fetchedAt, int observedAt) =>
    QuoteSet(
      source: source,
      fetchedAtMs: fetchedAt,
      prices: {
        for (final karat in [24, 21, 18])
          karat: (
            dealer: 'test',
            quotedAtMs: observedAt,
            buy: 50000,
            sell: 51000,
            stale: false,
          ),
      },
    );
