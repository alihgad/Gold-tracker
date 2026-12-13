import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../../core/database.dart';
import '../../ledger/data/trade_record.dart';
import '../../ledger/domain/replay.dart';
import '../../prices/domain/quote_set.dart';
import '../../analytics/data/snapshots.dart';
import '../../settings/data/photo_store.dart';
import 'envelope.dart';

const _tradeKeys = <String>{
  'id',
  'kind',
  'karat',
  'weight_mg',
  'total_piastres',
  'input_mode',
  'input_price_piastres',
  'occurred_at_utc',
  'note',
  'created_at_utc',
  'updated_at_utc',
};
const _setKeys = <String>{'id', 'source', 'fetched_at_utc'};
const _priceKeys = <String>{
  'set_id',
  'karat',
  'dealer',
  'quoted_at_utc',
  'dealer_buy_piastres_per_gram',
  'dealer_sell_piastres_per_gram',
  'stale',
};
const _settingKeys = <String>{
  'locale',
  'theme',
  'hideAmounts',
  'onboardingStep',
  'onboardingComplete',
  'name',
};
const maxPortableRows = 100000;

final class ValidatedBackup {
  const ValidatedBackup({
    required this.transactions,
    required this.quoteSets,
    required this.goldPrices,
    required this.settings,
    required this.photo,
  });

  final List<Map<String, Object?>> transactions;
  final List<Map<String, Object?>> quoteSets;
  final List<Map<String, Object?>> goldPrices;
  final Map<String, Object?> settings;
  final Uint8List? photo;

  int get tradeCount => transactions.length;
  int get quoteCount => quoteSets.length;
}

final class RestorePreview {
  const RestorePreview(this.backup, this.ledgerRevision);

  final ValidatedBackup backup;
  final int ledgerRevision;

  bool isCurrent(int? revision) => revision == ledgerRevision;
}

ValidatedBackup decodeAndValidateBackup(List<int> clear) {
  try {
    final root = _StrictJson(utf8.decode(clear, allowMalformed: false)).parse();
    if (root is! Map<String, Object?> ||
        !_sameKeys(root, {
          'schema',
          'transactions',
          'quote_sets',
          'gold_prices',
          'settings',
          'photo',
        }) ||
        root['schema'] != 1) {
      throw const FormatException();
    }
    final transactions = _rows(root['transactions'], _tradeKeys);
    final sets = _rows(root['quote_sets'], _setKeys);
    final prices = _rows(root['gold_prices'], _priceKeys);
    if (transactions.length > maxPortableRows ||
        sets.length > maxPortableRows ||
        prices.length > maxPortableRows) {
      throw const FormatException();
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final ids = <int>{};
    final trades = <Trade>[];
    for (final row in transactions) {
      final record = TradeRecord.fromRow(row);
      if (record.trade.id > 9007199254740991 || !ids.add(record.trade.id)) {
        throw const FormatException();
      }
      if (record.trade.timeMs > now ||
          record.createdAtMs > now ||
          record.updatedAtMs > now ||
          record.updatedAtMs < record.createdAtMs) {
        throw const FormatException();
      }
      trades.add(record.trade);
    }
    replay(trades, nowMs: now);
    final setIds = <int>{};
    final setObservations = <String>{};
    final setRowsById = <int, Map<String, Object?>>{};
    final quoteSetById = <int, Map<int, Quote>>{};
    final sources = <int, QuoteSource>{};
    for (final row in sets) {
      final id = _int(row, 'id');
      if (id <= 0 || id > 9007199254740991 || !setIds.add(id)) {
        throw const FormatException();
      }
      final source = QuoteSource.values
          .where((s) => s.name == row['source'])
          .firstOrNull;
      final fetched = _int(row, 'fetched_at_utc');
      if (source == null || fetched < 0 || fetched > now) {
        throw const FormatException();
      }
      if (!setObservations.add('${source.name}:$fetched')) {
        throw const FormatException();
      }
      sources[id] = source;
      setRowsById[id] = row;
      quoteSetById[id] = {};
    }
    for (final row in prices) {
      final setId = _int(row, 'set_id');
      final quotes = quoteSetById[setId];
      if (quotes == null) throw const FormatException();
      final karat = _int(row, 'karat');
      final stale = _int(row, 'stale');
      final quote = (
        dealer: row['dealer'] as String?,
        quotedAtMs: row['quoted_at_utc'] as int?,
        buy: row['dealer_buy_piastres_per_gram'] as int?,
        sell: row['dealer_sell_piastres_per_gram'] as int?,
        stale: stale == 1,
      );
      if ((stale != 0 && stale != 1) || quotes.containsKey(karat)) {
        throw const FormatException();
      }
      quotes[karat] = quote;
    }
    for (final entry in quoteSetById.entries) {
      final row = setRowsById[entry.key]!;
      QuoteSet(
        id: entry.key,
        source: sources[entry.key]!,
        fetchedAtMs: _int(row, 'fetched_at_utc'),
        prices: entry.value,
      );
    }
    final rawSettings = root['settings'];
    if (rawSettings is! Map<String, Object?> ||
        !_sameKeys(rawSettings, _settingKeys)) {
      throw const FormatException();
    }
    final locale = rawSettings['locale'];
    final theme = rawSettings['theme'];
    final step = rawSettings['onboardingStep'];
    final name = rawSettings['name'];
    if ((locale != null && locale != 'en' && locale != 'ar') ||
        !const ['system', 'light', 'dark'].contains(theme) ||
        step is! int ||
        (step != 0 && step != 1) ||
        rawSettings['hideAmounts'] is! bool ||
        rawSettings['onboardingComplete'] is! bool ||
        (name != null && (name is! String || name.runes.length > 80))) {
      throw const FormatException();
    }
    final photoValue = root['photo'];
    Uint8List? photo;
    if (photoValue != null) {
      if (photoValue is! String ||
          photoValue.length > ((maxProfilePhotoBytes + 2) ~/ 3) * 4 ||
          !RegExp(
            r'^(?:[A-Za-z0-9+/]{4})*(?:[A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?$',
          ).hasMatch(photoValue)) {
        throw const FormatException();
      }
      photo = Uint8List.fromList(base64Decode(photoValue));
      if (base64Encode(photo) != photoValue) throw const FormatException();
      // Image signature and dimensions are checked before it can be staged.
    }
    return ValidatedBackup(
      transactions: transactions,
      quoteSets: sets,
      goldPrices: prices,
      settings: Map.unmodifiable(rawSettings),
      photo: photo,
    );
  } on BackupIssue {
    rethrow;
  } catch (_) {
    throw BackupIssue.invalid;
  }
}

Future<void> validateBackupPhoto(ValidatedBackup backup) async {
  if (backup.photo case final bytes?) await validateProfilePhoto(bytes);
}

Future<String?> replacePortableData({
  required GoldDatabase database,
  required PhotoStore photos,
  required ValidatedBackup backup,
}) async {
  String? staged;
  if (backup.photo case final bytes?) staged = await photos.stageBytes(bytes);
  final db = await database.open();
  String? previous;
  try {
    previous = await db.transaction((txn) async {
      final settings = <String, String>{
        'theme': backup.settings['theme'] as String,
        'hide_balances': '${backup.settings['hideAmounts']}',
        'onboarding_step': '${backup.settings['onboardingStep']}',
        'onboarding_complete': '${backup.settings['onboardingComplete']}',
        'profile_name': backup.settings['name'] as String? ?? '',
      };
      if (backup.settings['locale'] case final String locale) {
        settings['language'] = locale;
      }
      final old = await txn.query(
        'settings',
        columns: ['value'],
        where: 'key = ?',
        whereArgs: ['profile_photo'],
      );
      final oldPhoto = old.isEmpty
          ? null
          : jsonDecode(old.single['value'] as String) as String?;
      await txn.delete('portfolio_snapshots');
      await txn.delete('gold_prices');
      await txn.delete('quote_sets');
      await txn.delete('transactions');
      await txn.delete('settings');
      for (final row in backup.transactions) {
        await txn.insert('transactions', row);
      }
      for (final row in backup.quoteSets) {
        await txn.insert('quote_sets', row);
      }
      for (final row in backup.goldPrices) {
        await txn.insert('gold_prices', row);
      }
      settings['profile_photo'] = jsonEncode(staged);
      for (final entry in settings.entries) {
        await txn.insert('settings', {'key': entry.key, 'value': entry.value});
      }
      final check = await txn.rawQuery('PRAGMA foreign_key_check');
      if (check.isNotEmpty) throw const FormatException();
      replay(backup.transactions.map(TradeRecord.fromRow).map((r) => r.trade));
      await rebuildSnapshots(txn);
      return oldPhoto;
    });
  } catch (_) {
    if (staged != null) await photos.discard(staged);
    rethrow;
  }
  if (previous != null && previous != staged) await photos.discard(previous);
  try {
    await photos.cleanUnreferenced(staged);
  } on FileSystemException {
    /* committed references remain authoritative */
  }
  return previous;
}

List<Map<String, Object?>> _rows(Object? value, Set<String> keys) {
  if (value is! List<Object?>) throw const FormatException();
  return value
      .map((row) {
        if (row is! Map<String, Object?> || !_sameKeys(row, keys)) {
          throw const FormatException();
        }
        return Map<String, Object?>.unmodifiable(row);
      })
      .toList(growable: false);
}

bool _sameKeys(Map<String, Object?> value, Set<String> keys) =>
    value.length == keys.length && value.keys.toSet().containsAll(keys);
int _int(Map<String, Object?> row, String key) {
  final value = row[key];
  if (value is! int) throw const FormatException();
  return value;
}

/// Small strict JSON reader: rejects duplicate keys and limits nesting before
/// materializing maps. The subsequent typed validation enforces exact schemas.
final class _StrictJson {
  _StrictJson(this.source);
  final String source;
  int index = 0;
  Object? parse() {
    final value = _value(0);
    _space();
    if (index != source.length) throw const FormatException();
    return value;
  }

  Object? _value(int depth) {
    if (depth > 6) throw const FormatException();
    _space();
    if (index >= source.length) throw const FormatException();
    final char = source[index];
    if (char == '{') return _object(depth + 1);
    if (char == '[') return _array(depth + 1);
    if (char == '"') return _string();
    for (final pair in {'true': true, 'false': false, 'null': null}.entries) {
      if (source.startsWith(pair.key, index)) {
        index += pair.key.length;
        return pair.value;
      }
    }
    final match = RegExp(r'-?(?:0|[1-9][0-9]*)').matchAsPrefix(source, index);
    if (match == null) throw const FormatException();
    index = match.end;
    return int.parse(match.group(0)!);
  }

  Map<String, Object?> _object(int depth) {
    index++;
    _space();
    final out = <String, Object?>{};
    if (_take('}')) return out;
    while (true) {
      _space();
      if (index >= source.length || source[index] != '"') {
        throw const FormatException();
      }
      final key = _string();
      if (out.containsKey(key)) throw const FormatException();
      _space();
      if (!_take(':')) throw const FormatException();
      out[key] = _value(depth);
      _space();
      if (_take('}')) return out;
      if (!_take(',')) throw const FormatException();
    }
  }

  List<Object?> _array(int depth) {
    index++;
    _space();
    final out = <Object?>[];
    if (_take(']')) return out;
    while (true) {
      out.add(_value(depth));
      _space();
      if (_take(']')) return out;
      if (!_take(',')) throw const FormatException();
    }
  }

  String _string() {
    final start = index;
    index++;
    var escaped = false;
    while (index < source.length) {
      final c = source.codeUnitAt(index++);
      if (escaped) {
        escaped = false;
        continue;
      }
      if (c == 92) {
        escaped = true;
        continue;
      }
      if (c == 34) return jsonDecode(source.substring(start, index)) as String;
      if (c < 32) throw const FormatException();
    }
    throw const FormatException();
  }

  void _space() {
    while (index < source.length && ' \t\r\n'.contains(source[index])) {
      index++;
    }
  }

  bool _take(String char) {
    if (index < source.length && source[index] == char) {
      index++;
      return true;
    }
    return false;
  }
}
