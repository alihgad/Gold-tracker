import '../../../core/decimal.dart';
import '../domain/replay.dart';

const tradeColumns = [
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
];

final class TradeRecord {
  const TradeRecord._(
    this.trade,
    this.note,
    this.createdAtMs,
    this.updatedAtMs,
  );

  final Trade trade;
  final String? note;
  final int createdAtMs;
  final int updatedAtMs;

  DateTime get occurredAt =>
      DateTime.fromMillisecondsSinceEpoch(trade.timeMs, isUtc: true);

  factory TradeRecord.fromRow(Map<String, Object?> row) {
    final kind = switch (row['kind']) {
      'buy' => Kind.buy,
      'sell' => Kind.sell,
      _ => throw const FormatException(),
    };
    final mode = switch (row['input_mode']) {
      'per_gram' => InputMode.perGram,
      'total' => InputMode.total,
      _ => throw const FormatException(),
    };
    final id = _integer(row, 'id');
    final time = _integer(row, 'occurred_at_utc');
    final created = _integer(row, 'created_at_utc');
    final updated = _integer(row, 'updated_at_utc');
    final karat = _integer(row, 'karat');
    if (id <= 0 ||
        time < 0 ||
        created < 0 ||
        updated < 0 ||
        !_karats.contains(karat)) {
      throw const FormatException();
    }
    final note = row['note'];
    if (note != null && (note is! String || note.runes.length > 500)) {
      throw const FormatException();
    }
    try {
      final trade = Trade(
        id,
        time,
        kind,
        karat,
        positive(_integer(row, 'weight_mg')),
        positive(_integer(row, 'input_price_piastres')),
        mode,
      );
      if (trade.total != _integer(row, 'total_piastres')) {
        throw const FormatException();
      }
      return TradeRecord._(trade, note as String?, created, updated);
    } on RangeError {
      throw const FormatException();
    }
  }
}

const _karats = {18, 21, 24};

int _integer(Map<String, Object?> row, String column) {
  final value = row[column];
  if (value is! int) throw const FormatException();
  return value;
}

Map<String, Object?> encodeTrade(TradeDraft draft, String? note, int nowMs) {
  if (draft.timeMs < 0 || draft.timeMs > nowMs) {
    throw RangeError('trade time');
  }
  if (!_karats.contains(draft.karat)) throw ArgumentError('karat');
  final trimmed = note?.trim();
  if (trimmed != null && trimmed.runes.length > 500) {
    throw ArgumentError('note length');
  }
  final trade = Trade(
    1,
    draft.timeMs,
    draft.kind,
    draft.karat,
    positive(draft.mg),
    positive(draft.input),
    draft.mode,
  );
  return {
    'kind': trade.kind.name,
    'karat': trade.karat,
    'weight_mg': trade.mg,
    'total_piastres': trade.total,
    'input_mode': trade.mode == InputMode.perGram ? 'per_gram' : 'total',
    'input_price_piastres': trade.input,
    'occurred_at_utc': trade.timeMs,
    'note': trimmed == null || trimmed.isEmpty ? null : trimmed,
    'updated_at_utc': nowMs,
  };
}
