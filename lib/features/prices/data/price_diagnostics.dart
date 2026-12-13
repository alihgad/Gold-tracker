import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../domain/quote_set.dart';

typedef PriceDiagnosticWriter = void Function(String message);

final class PriceDiagnostics {
  const PriceDiagnostics({PriceDiagnosticWriter? writer})
    : _writer = writer ?? _writeDebug,
      _enabled = writer != null || kDebugMode;

  final PriceDiagnosticWriter _writer;
  final bool _enabled;

  void record(String event) {
    if (_enabled) _writer(event);
  }

  void quoteSet(String stage, QuoteSet? set, {int? evaluatedAtMs}) {
    if (!_enabled) return;
    if (set == null) {
      record('prices.$stage source=none');
      return;
    }

    final rows = set.prices.entries
        .map(
          (entry) =>
              '${entry.key}k:buy=${entry.value.buy ?? 'none'},'
              'sell=${entry.value.sell ?? 'none'},'
              'quotedAtMs=${entry.value.quotedAtMs ?? 'unknown'}',
        )
        .join(';');
    final freshness = evaluatedAtMs == null
        ? 'unknown'
        : set.freshness(evaluatedAtMs).name;
    record(
      'prices.$stage source=${set.source.name} unit=piastres_per_gram '
      'fetchedAtMs=${set.fetchedAtMs} '
      'freshness=$freshness rows=[$rows]',
    );
  }

  static void _writeDebug(String message) {
    developer.log(message, name: 'gold_tracker.prices');
  }
}
