import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/features/prices/data/price_diagnostics.dart';
import 'package:gold_tracker/features/prices/domain/quote_set.dart';

void main() {
  test(
    'logs normalized quote values without provider-supplied dealer text',
    () {
      final events = <String>[];
      final diagnostics = PriceDiagnostics(writer: events.add);
      final set = QuoteSet(
        source: QuoteSource.daleelak,
        fetchedAtMs: 2000,
        prices: {
          24: (
            dealer: 'unexpected dealer text',
            quotedAtMs: 1000,
            buy: 682268,
            sell: 689000,
            stale: false,
          ),
        },
      );

      diagnostics.quoteSet('view_state', set, evaluatedAtMs: 2000);

      expect(events, hasLength(1));
      expect(events.single, contains('source=daleelak'));
      expect(events.single, contains('24k:buy=682268,sell=689000'));
      expect(events.single, contains('freshness=fresh'));
      expect(events.single, isNot(contains('unexpected dealer text')));
    },
  );
}
