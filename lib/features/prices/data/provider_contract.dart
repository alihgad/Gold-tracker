import 'dart:convert';

import '../domain/quote_set.dart';

/// Parses JSON numeric tokens as strings first so piastres are derived from
/// the original decimal text instead of a binary floating point value.
dynamic _parseExactJson(List<int> bytes) {
  final input = utf8.decode(bytes, allowMalformed: false);
  if (bytes.length > 1024 * 1024)
    throw const FormatException('response too large');
  final out = StringBuffer();
  var quoted = false;
  var escaped = false;
  for (var i = 0; i < input.length; i++) {
    final c = input[i];
    if (quoted) {
      out.write(c);
      if (escaped) {
        escaped = false;
      } else if (c == r'\') {
        escaped = true;
      } else if (c == '"') {
        quoted = false;
      }
      continue;
    }
    if (c == '"') {
      quoted = true;
      out.write(c);
    } else if (c == '-' || (c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57)) {
      final start = i;
      if (c == '-') i++;
      while (i + 1 < input.length &&
          input[i + 1].codeUnitAt(0) >= 48 &&
          input[i + 1].codeUnitAt(0) <= 57)
        i++;
      if (i + 1 < input.length && input[i + 1] == '.') {
        i++;
        while (i + 1 < input.length &&
            input[i + 1].codeUnitAt(0) >= 48 &&
            input[i + 1].codeUnitAt(0) <= 57)
          i++;
      }
      final token = input.substring(start, i + 1);
      out.write(jsonEncode('§$token'));
    } else {
      out.write(c);
    }
  }
  return jsonDecode(out.toString());
}

int _money(dynamic value) {
  if (value is! String || !value.startsWith('§')) {
    throw const FormatException('price must be a JSON number');
  }
  final token = value.substring(1);
  if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(token)) {
    throw const FormatException('invalid price token');
  }
  final parts = token.split('.');
  final cents =
      BigInt.parse(parts[0]) * BigInt.from(100) +
      BigInt.parse((parts.length == 1 ? '' : parts[1]).padRight(2, '0'));
  if (cents <= BigInt.zero || cents > BigInt.from(9007199254740991))
    throw const FormatException('invalid price');
  return cents.toInt();
}

int? _time(dynamic value) {
  if (value == null) return null;
  if (value is! String) throw const FormatException('invalid timestamp');
  final parsed = DateTime.tryParse(value);
  if (parsed == null || !RegExp(r'(Z|[+-]\d\d:\d\d)$').hasMatch(value))
    throw const FormatException('invalid timestamp');
  return parsed.toUtc().millisecondsSinceEpoch;
}

QuoteSet parseDaleelak(List<int> bytes, {required int fetchedAtMs}) {
  final root = _parseExactJson(bytes);
  if (root is! Map || root['schemaVersion'] != '§1' || root['assets'] is! List)
    throw const FormatException('invalid feed');
  final rows = <int, Quote>{};
  for (final asset in root['assets'] as List) {
    if (asset is! Map) continue;
    final match = RegExp(r'^gold-(24|21|18)k$').firstMatch('${asset['slug']}');
    if (match == null) continue;
    final karat = int.parse(match[1]!);
    if (rows.containsKey(karat)) throw const FormatException('duplicate karat');
    if (asset['unit'] != 'EGP/g' || asset['sellers'] is! List)
      throw const FormatException('unknown unit');
    final quoted = _time(asset['observedAt']);
    final stale =
        asset['freshness'] is Map &&
        (asset['freshness'] as Map)['stale'] == true;
    ({String name, int buy, int? sell})? best;
    for (final seller in asset['sellers'] as List) {
      if (seller is! Map ||
          seller['seller'] is! String ||
          (seller['seller'] as String).trim().isEmpty)
        continue;
      try {
        final buy = _money(seller['buy']);
        final sell = seller['sell'] == null ? null : _money(seller['sell']);
        if (sell != null && buy > sell) continue;
        final item = (
          name: (seller['seller'] as String).trim(),
          buy: buy,
          sell: sell,
        );
        if (best == null ||
            item.buy > best.buy ||
            (item.buy == best.buy && item.name.compareTo(best.name) < 0))
          best = item;
      } on FormatException {
        continue;
      }
    }
    if (best != null)
      rows[karat] = (
        dealer: best.name,
        quotedAtMs: quoted,
        buy: best.buy,
        sell: best.sell,
        stale: stale,
      );
  }
  if (rows.isEmpty) throw const FormatException('no supported karats');
  return QuoteSet(
    source: QuoteSource.daleelak,
    fetchedAtMs: fetchedAtMs,
    prices: rows,
  );
}

QuoteSet parseQintar(List<int> bytes, {required int fetchedAtMs}) {
  final root = _parseExactJson(bytes);
  if (root is! Map || root['success'] != true || root['data'] is! Map)
    throw const FormatException('invalid feed');
  final data = root['data'] as Map;
  if (data['gold'] is! Map) throw const FormatException('missing gold');
  final gold = data['gold'] as Map;
  final quoted = _time(data['lastUpdated']);
  final rows = <int, Quote>{};
  for (final karat in [24, 21, 18]) {
    final row = gold['K$karat'];
    if (row == null) continue;
    if (row is! Map) throw const FormatException('invalid row');
    rows[karat] = (
      dealer: null,
      quotedAtMs: quoted,
      buy: _money(row['buy']),
      sell: _money(row['sell']),
      stale: false,
    );
  }
  if (rows.isEmpty) throw const FormatException('no supported karats');
  return QuoteSet(
    source: QuoteSource.qintar,
    fetchedAtMs: fetchedAtMs,
    prices: rows,
  );
}
