import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/features/prices/data/provider_contract.dart';
import 'package:gold_tracker/features/prices/domain/quote_set.dart';

void main() {
  const now = 1797206400000;

  test('Daleelak selects the highest valid dealer row and preserves exact decimals', () {
    final bytes = utf8.encode(
      '''{"schemaVersion":1,"assets":[{"slug":"gold-24k","unit":"EGP/g","observedAt":"2026-12-12T13:57:00.000Z","freshness":{"stale":false},"sellers":[{"seller":"BTC","buy":6767.68,"sell":6838.38},{"seller":"Gold Net Trading (GNT)","buy":6822.68,"sell":6890}]}]}''',
    );
    final set = parseDaleelak(bytes, fetchedAtMs: now);
    expect(set.prices[24]?.buy, 682268);
    expect(set.prices[24]?.sell, 689000);
    expect(set.prices[24]?.dealer, 'Gold Net Trading (GNT)');
  });

  test('Daleelak breaks ties by dealer name and rejects duplicate karats and units', () {
    List<int> body(String extra, {String unit = 'EGP/g'}) => utf8.encode(
      '''{"schemaVersion":1,"assets":[{"slug":"gold-24k","unit":"$unit","freshness":{"stale":false},"sellers":[{"seller":"Z","buy":10,"sell":11},{"seller":"A","buy":10,"sell":11}]$extra}]}''',
    );
    expect(parseDaleelak(body(''), fetchedAtMs: now).prices[24]?.dealer, 'A');
    expect(
      () => parseDaleelak(
        body(',{"slug":"gold-24k","unit":"EGP/g","sellers":[]}'),
        fetchedAtMs: now,
      ),
      throwsFormatException,
    );
    expect(
      () => parseDaleelak(body('', unit: 'USD/g'), fetchedAtMs: now),
      throwsFormatException,
    );
    expect(
      () => parseQintar(
        utf8.encode(
          '{"success":true,"data":{"gold":{"K24":{"buy":"1.00","sell":2}}}}',
        ),
        fetchedAtMs: now,
      ),
      throwsFormatException,
    );
    expect(
      () => parseDaleelak(
        utf8.encode(
          '{"schemaVersion":"1","assets":[{"slug":"gold-24k","unit":"EGP/g","sellers":[{"seller":"A","buy":1,"sell":2}]}]}',
        ),
        fetchedAtMs: now,
      ),
      throwsFormatException,
    );
    expect(
      () => parseQintar(
        utf8.encode(
          '{"success":true,"data":{"gold":{"K24":{"buy":1,"sell":2,"buy":3}}}}',
        ),
        fetchedAtMs: now,
      ),
      throwsFormatException,
    );
    expect(
      () => parseQintar(
        utf8.encode(
          '{"success":true,"data":{"gold":{"K24":{"buy":"§123.45","sell":124}}}}',
        ),
        fetchedAtMs: now,
      ),
      throwsFormatException,
    );
    expect(
      () => parseDaleelak(
        utf8.encode(
          '{"schemaVersion":1,"assets":[{"slug":"gold-24k","unit":"EGP/g","observedAt":"2026-12-12T13:57:00Z","freshness":{"stale":"false"},"sellers":[{"seller":"A","buy":1,"sell":2}]}]}',
        ),
        fetchedAtMs: now,
      ),
      throwsFormatException,
    );
    expect(
      () => parseDaleelak(
        utf8.encode(
          '{"schemaVersion":1,"assets":[{"slug":"gold-24k","unit":"EGP/g","observedAt":"2026-12-12T13:57:00Z","sellers":[{"seller":"A","buy":1,"sell":2}]}]}',
        ),
        fetchedAtMs: now,
      ),
      throwsFormatException,
    );
  });

  test('Qintar maps live documented values and quote timestamp', () {
    final set = parseQintar(
      utf8.encode(
        '''{"success":true,"data":{"gold":{"K24":{"buy":6674.15,"sell":6755.38},"K21":{"buy":5840.17,"sell":5911.25},"K18":{"buy":5032,"sell":5049}},"lastUpdated":"2026-12-13T23:30:20.050Z"}}''',
      ),
      fetchedAtMs: now,
    );
    expect(set.dealerBuys, {24: 667415, 21: 584017, 18: 503200});
    expect(set.prices.map((karat, quote) => MapEntry(karat, quote.sell)), {
      24: 675538,
      21: 591125,
      18: 504900,
    });
    expect(
      set.prices[24]?.quotedAtMs,
      DateTime.utc(2026, 12, 13, 23, 30, 20, 50).millisecondsSinceEpoch,
    );
  });

  test('both parsers reject false success, unsupported precision, duplicate karats and invalid time', () {
    expect(
      () => parseQintar(
        utf8.encode('{"success":false,"data":{}}'),
        fetchedAtMs: now,
      ),
      throwsFormatException,
    );
    expect(
      () => parseQintar(
        utf8.encode(
          '{"success":true,"data":{"gold":{"K24":{"buy":1.234,"sell":2}}}}',
        ),
        fetchedAtMs: now,
      ),
      throwsFormatException,
    );
    expect(
      () => parseQintar(
        utf8.encode(
          '{"success":true,"data":{"gold":{"K24":{"buy":2,"sell":1}}}}',
        ),
        fetchedAtMs: now,
      ),
      throwsFormatException,
    );
    expect(
      () => parseDaleelak(
        utf8.encode(
          '{"schemaVersion":1,"assets":[{"slug":"gold-24k","unit":"EGP/g","observedAt":"yesterday","sellers":[]}]}',
        ),
        fetchedAtMs: now,
      ),
      throwsFormatException,
    );
  });

  test('approved primary and fallback providers are enabled', () {
    expect(approvedSources, {QuoteSource.daleelak, QuoteSource.qintar});
    final candidate = QuoteSet(
      source: QuoteSource.daleelak,
      fetchedAtMs: now,
      prices: {
        24: (dealer: null, quotedAtMs: now, buy: 1, sell: 2, stale: false),
      },
    );
    expect(
      selectQuotes([candidate], now),
      same(candidate),
    ); // Pure ranking; repository applies source gate.
  });
}
