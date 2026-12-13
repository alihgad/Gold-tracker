import 'dart:convert';

import '../domain/quote_set.dart';

/// Parses JSON numeric tokens as strings first so piastres are derived from
/// the original decimal text instead of a binary floating point value.
dynamic _parseExactJson(List<int> bytes) {
  if (bytes.length > 1024 * 1024) {
    throw const FormatException('response too large');
  }
  return _ExactJson(utf8.decode(bytes, allowMalformed: false)).parse();
}

int _money(dynamic value) {
  if (value is! _JsonNumber) {
    throw const FormatException('price must be a JSON number');
  }
  final token = value.text;
  if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(token)) {
    throw const FormatException('invalid price token');
  }
  final parts = token.split('.');
  final cents =
      BigInt.parse(parts[0]) * BigInt.from(100) +
      BigInt.parse((parts.length == 1 ? '' : parts[1]).padRight(2, '0'));
  if (cents <= BigInt.zero || cents > BigInt.from(9007199254740991)) {
    throw const FormatException('invalid price');
  }
  return cents.toInt();
}

int? _time(dynamic value) {
  if (value == null) return null;
  if (value is! String) throw const FormatException('invalid timestamp');
  final parsed = DateTime.tryParse(value);
  if (parsed == null || !RegExp(r'(Z|[+-]\d\d:\d\d)$').hasMatch(value)) {
    throw const FormatException('invalid timestamp');
  }
  return parsed.toUtc().millisecondsSinceEpoch;
}

QuoteSet parseDaleelak(List<int> bytes, {required int fetchedAtMs}) {
  final root = _parseExactJson(bytes);
  if (root is! Map ||
      root['schemaVersion'] is! _JsonNumber ||
      (root['schemaVersion'] as _JsonNumber).text != '1' ||
      root['assets'] is! List) {
    throw const FormatException('invalid feed');
  }
  final rows = <int, Quote>{};
  for (final asset in root['assets'] as List) {
    if (asset is! Map) continue;
    final match = RegExp(r'^gold-(24|21|18)k$').firstMatch('${asset['slug']}');
    if (match == null) continue;
    final karat = int.parse(match[1]!);
    if (rows.containsKey(karat)) throw const FormatException('duplicate karat');
    if (asset['unit'] != 'EGP/g' || asset['sellers'] is! List) {
      throw const FormatException('unknown unit');
    }
    final quoted = _time(asset['observedAt']);
    final freshness = asset['freshness'];
    if (freshness is! Map || freshness['stale'] is! bool) {
      throw const FormatException('invalid freshness');
    }
    final stale = freshness['stale'] as bool;
    ({String name, int buy, int? sell})? best;
    for (final seller in asset['sellers'] as List) {
      if (seller is! Map ||
          seller['seller'] is! String ||
          (seller['seller'] as String).trim().isEmpty) {
        continue;
      }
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
            (item.buy == best.buy && item.name.compareTo(best.name) < 0)) {
          best = item;
        }
      } on FormatException {
        continue;
      }
    }
    if (best != null) {
      rows[karat] = (
        dealer: best.name,
        quotedAtMs: quoted,
        buy: best.buy,
        sell: best.sell,
        stale: stale,
      );
    }
  }
  if (rows.isEmpty) throw const FormatException('no supported karats');
  return QuoteSet(
    source: QuoteSource.daleelak,
    fetchedAtMs: fetchedAtMs,
    prices: rows,
  );
}

final class _JsonNumber {
  const _JsonNumber(this.text);
  final String text;
}

/// Strict bounded parser that preserves numeric source tokens and rejects
/// duplicate object keys before any provider-specific normalization.
final class _ExactJson {
  _ExactJson(this.source);
  final String source;
  int index = 0;
  static final _number = RegExp(
    r'-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?',
  );

  Object? parse() {
    final value = _value(0);
    _space();
    if (index != source.length) throw const FormatException('trailing data');
    return value;
  }

  Object? _value(int depth) {
    if (depth > 64) throw const FormatException('nesting too deep');
    _space();
    if (index >= source.length) throw const FormatException('unexpected end');
    switch (source[index]) {
      case '{':
        return _object(depth + 1);
      case '[':
        return _array(depth + 1);
      case '"':
        return _string();
      case 't':
        return _literal('true', true);
      case 'f':
        return _literal('false', false);
      case 'n':
        return _literal('null', null);
      default:
        final match = _number.matchAsPrefix(source, index);
        if (match == null) throw const FormatException('invalid token');
        index = match.end;
        return _JsonNumber(match.group(0)!);
    }
  }

  Map<String, Object?> _object(int depth) {
    index++;
    _space();
    final values = <String, Object?>{};
    if (_take('}')) return values;
    while (true) {
      _space();
      if (index >= source.length || source[index] != '"') {
        throw const FormatException('invalid object key');
      }
      final key = _string();
      if (values.containsKey(key)) throw const FormatException('duplicate key');
      _space();
      if (!_take(':')) throw const FormatException('missing colon');
      values[key] = _value(depth);
      _space();
      if (_take('}')) return values;
      if (!_take(',')) throw const FormatException('missing comma');
    }
  }

  List<Object?> _array(int depth) {
    index++;
    _space();
    final values = <Object?>[];
    if (_take(']')) return values;
    while (true) {
      values.add(_value(depth));
      _space();
      if (_take(']')) return values;
      if (!_take(',')) throw const FormatException('missing comma');
    }
  }

  String _string() {
    final start = index++;
    var escaped = false;
    while (index < source.length) {
      final code = source.codeUnitAt(index++);
      if (escaped) {
        escaped = false;
      } else if (code == 92) {
        escaped = true;
      } else if (code == 34) {
        return jsonDecode(source.substring(start, index)) as String;
      } else if (code < 32) {
        throw const FormatException('invalid string');
      }
    }
    throw const FormatException('unterminated string');
  }

  Object? _literal(String token, Object? value) {
    if (!source.startsWith(token, index)) {
      throw const FormatException('invalid literal');
    }
    index += token.length;
    return value;
  }

  void _space() {
    while (index < source.length &&
        const {' ', '\t', '\r', '\n'}.contains(source[index])) {
      index++;
    }
  }

  bool _take(String token) {
    if (index < source.length && source[index] == token) {
      index++;
      return true;
    }
    return false;
  }
}

QuoteSet parseQintar(List<int> bytes, {required int fetchedAtMs}) {
  final root = _parseExactJson(bytes);
  if (root is! Map || root['success'] != true || root['data'] is! Map) {
    throw const FormatException('invalid feed');
  }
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
