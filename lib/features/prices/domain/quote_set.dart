import '../../../core/decimal.dart';

enum QuoteSource { daleelak, qintar }

enum Freshness { fresh, stale, unknown, unavailable }

enum QuoteFailure { offline, timeout, rateLimit, invalid, storage }

// Keep network access and display permissions aligned. See PRICE_EVIDENCE.md.
const approvedSources = <QuoteSource>{QuoteSource.daleelak, QuoteSource.qintar};
const maxSkew = Duration(minutes: 5);
const maxAge = Duration(hours: 2);

typedef Quote = ({
  String? dealer,
  int? quotedAtMs,
  int? buy,
  int? sell,
  bool stale,
});

final class QuoteSet {
  QuoteSet({
    this.id,
    required this.source,
    required this.fetchedAtMs,
    required Map<int, Quote> prices,
  }) : prices = Map.unmodifiable(prices) {
    if (prices.isEmpty || fetchedAtMs < 0 || fetchedAtMs > 8640000000000000) {
      throw const FormatException();
    }
    for (final row in prices.entries) {
      final q = row.value;
      if (!const [24, 21, 18].contains(row.key) ||
          (q.sell == null && q.buy == null) ||
          (q.dealer != null && q.dealer!.trim().isEmpty) ||
          (q.buy != null && q.sell != null && q.buy! > q.sell!) ||
          (q.quotedAtMs != null &&
              (q.quotedAtMs! < 0 ||
                  q.quotedAtMs! > fetchedAtMs + maxSkew.inMilliseconds))) {
        throw const FormatException();
      }
      if (q.sell != null) positive(q.sell!);
      if (q.buy != null) positive(q.buy!);
    }
  }
  final int? id;
  final QuoteSource source;
  final int fetchedAtMs;
  final Map<int, Quote> prices;
  Map<int, int> get dealerBuys => Map.unmodifiable({
    for (final e in prices.entries)
      if (e.value.buy != null) e.key: e.value.buy!,
  });
  bool get complete =>
      prices.length == 3 && prices.values.every((q) => q.buy != null);
  int? get observedAtMs {
    int? oldest;
    for (final price in prices.values) {
      final at = price.quotedAtMs;
      if (at == null) return null;
      if (oldest == null || at < oldest) oldest = at;
    }
    return oldest;
  }

  Freshness freshness(int nowMs) {
    if (fetchedAtMs > nowMs) return Freshness.unavailable;
    if (prices.values.any((q) => q.stale)) return Freshness.stale;
    final t = observedAtMs;
    if (t == null) return Freshness.unknown;
    return nowMs - t > maxAge.inMilliseconds
        ? Freshness.stale
        : Freshness.fresh;
  }

  bool sameObservation(QuoteSet other) =>
      source == other.source &&
      prices.length == other.prices.length &&
      prices.entries.every((e) => other.prices[e.key] == e.value);
}

// Higher quality first, never mix sides, karats or providers across sets.
QuoteSet? selectQuotes(Iterable<QuoteSet> candidates, int nowMs) {
  QuoteSet? best;
  int quality(QuoteSet s) =>
      (s.complete ? 3 : 0) +
      (s.observedAtMs == null
          ? 0
          : s.freshness(nowMs) == Freshness.fresh
          ? 2
          : 1);
  int compare(QuoteSet a, QuoteSet b) {
    final rank = quality(a).compareTo(quality(b));
    if (rank != 0) return rank;
    final date = (a.observedAtMs ?? a.fetchedAtMs).compareTo(
      b.observedAtMs ?? b.fetchedAtMs,
    );
    if (date != 0) return date;
    final source = b.source.index.compareTo(a.source.index);
    if (source != 0) return source;
    final fetched = a.fetchedAtMs.compareTo(b.fetchedAtMs);
    return fetched != 0 ? fetched : (a.id ?? 0).compareTo(b.id ?? 0);
  }

  for (final s in candidates) {
    if (s.fetchedAtMs <= nowMs && (best == null || compare(s, best) > 0)) {
      best = s;
    }
  }
  return best;
}
