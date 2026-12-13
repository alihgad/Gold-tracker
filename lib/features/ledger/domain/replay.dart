import '../../../core/decimal.dart';

enum Kind { buy, sell }

enum InputMode { perGram, total }

final class Trade {
  const Trade(
    this.id,
    this.timeMs,
    this.kind,
    this.karat,
    this.mg,
    this.input,
    this.mode,
  );
  final int id, timeMs, karat, mg, input;
  final Kind kind;
  final InputMode mode;
  int get total => mode == InputMode.total
      ? positive(input)
      : positive(roundedProduct(positive(input), positive(mg), 1000));

  static int compare(Trade a, Trade b) {
    final time = a.timeMs.compareTo(b.timeMs);
    return time == 0 ? a.id.compareTo(b.id) : time;
  }
}

typedef TradeDraft = ({
  int timeMs,
  Kind kind,
  int karat,
  int mg,
  int input,
  InputMode mode,
});

sealed class Mutation {
  const Mutation();
  const factory Mutation.add(TradeDraft draft, {String? note}) = AddTrade;
  const factory Mutation.edit(int id, TradeDraft draft, {String? note}) =
      EditTrade;
  const factory Mutation.remove(int id) = RemoveTrade;
}

final class AddTrade extends Mutation {
  const AddTrade(this.draft, {this.note});
  final TradeDraft draft;
  final String? note;
}

final class EditTrade extends Mutation {
  const EditTrade(this.id, this.draft, {this.note});
  final int id;
  final TradeDraft draft;
  final String? note;
}

final class RemoveTrade extends Mutation {
  const RemoveTrade(this.id);
  final int id;
}

final class Oversell extends StateError {
  Oversell(this.tradeId) : super('oversell');
  final int tradeId;
}

int _add(int a, int b) => bounded(BigInt.from(a) + BigInt.from(b));
typedef Position = ({
  int mg,
  int cost,
  int realized,
  int purchases,
  int proceeds,
});
const emptyPosition = (mg: 0, cost: 0, realized: 0, purchases: 0, proceeds: 0);

extension PositionAverage on Position {
  int? get averageCostPerGram =>
      mg == 0 ? null : roundedProduct(cost, 1000, mg);
}

typedef TradeEffect = ({
  int availableMg,
  int total,
  int? allocatedCost,
  int? saleDelta,
});

typedef Preview = ({
  TradeEffect? effect,
  Map<int, Position> positions,
  int baseRevision,
});

/// Uses the supplied insertion ID when one has been assigned by the caller.
/// Otherwise a new trade sorts after existing trades at the same instant.
Preview preview(
  List<Trade> current,
  Mutation proposal,
  int nowMs, {
  int baseRevision = 0,
  int? nextId,
}) {
  // Refuse malformed committed input even if the proposal would remove it.
  replay(current, nowMs: nowMs);
  final proposed = current.toList();
  final lastId = current.fold(0, (id, trade) => trade.id > id ? trade.id : id);
  final int id;
  final TradeDraft? draft;
  switch (proposal) {
    case AddTrade(draft: final added):
      id = nextId ?? lastId + 1;
      if (id <= lastId) throw ArgumentError('new trade ID');
      draft = added;
    case EditTrade(id: final editedId, draft: final edited):
      id = editedId;
      draft = edited;
    case RemoveTrade(id: final removedId):
      id = removedId;
      draft = null;
  }
  if (proposal is! AddTrade) {
    final index = proposed.indexWhere((trade) => trade.id == id);
    if (index < 0) throw StateError('missing trade');
    proposed.removeAt(index);
  }
  if (draft != null) {
    proposed.add(
      Trade(
        id,
        draft.timeMs,
        draft.kind,
        draft.karat,
        draft.mg,
        draft.input,
        draft.mode,
      ),
    );
  }
  final result = _replay(proposed, nowMs, draft == null ? null : id);
  return (
    effect: result.effect,
    positions: result.positions,
    baseRevision: baseRevision,
  );
}

Map<int, Position> replay(Iterable<Trade> trades, {int? nowMs}) => _replay(
  trades,
  nowMs ?? DateTime.now().millisecondsSinceEpoch,
  null,
).positions;

({Map<int, Position> positions, TradeEffect? effect}) _replay(
  Iterable<Trade> trades,
  int nowMs,
  int? candidateId, {
  void Function(int, Map<int, Position>)? observe,
}) {
  final result = {
    for (final k in [18, 21, 24]) k: emptyPosition,
  };
  final ordered = trades.toList()..sort(Trade.compare);
  final ids = <int>{};
  TradeEffect? effect;
  var totalWeight = 0;
  for (final t in ordered) {
    final p = result[t.karat];
    if (p == null || !ids.add(t.id) || t.id <= 0) {
      throw ArgumentError('trade');
    }
    if (t.timeMs < 0 || t.timeMs > nowMs) throw RangeError('trade time');
    final w = positive(t.mg);
    final total = t.total;
    int? allocated;
    if (t.kind == Kind.buy) {
      totalWeight = _add(totalWeight, w);
      result[t.karat] = (
        mg: _add(p.mg, w),
        cost: _add(p.cost, total),
        realized: p.realized,
        purchases: _add(p.purchases, total),
        proceeds: p.proceeds,
      );
    } else {
      if (w > p.mg) throw Oversell(t.id);
      totalWeight -= w;
      allocated = w == p.mg ? p.cost : roundedProduct(p.cost, w, p.mg);
      result[t.karat] = (
        mg: p.mg - w,
        cost: p.cost - allocated,
        realized: _add(p.realized, total - allocated),
        purchases: p.purchases,
        proceeds: _add(p.proceeds, total),
      );
    }
    if (observe != null) observe(t.timeMs, Map.unmodifiable(result));
    if (t.id == candidateId) {
      effect = (
        availableMg: p.mg,
        total: total,
        allocatedCost: allocated,
        saleDelta: allocated == null ? null : total - allocated,
      );
    }
  }
  // Lifetime spend and proceeds only increase, so the final aggregate also
  // bounds each earlier prefix's cost and realized gain or loss.
  _aggregate(result.values);
  return (positions: Map.unmodifiable(result), effect: effect);
}

/// Replay once and retain the final positions at each distinct trade time.
Map<int, Map<int, Position>> positionsByTime(
  Iterable<Trade> trades,
  int nowMs,
) {
  final result = <int, Map<int, Position>>{};
  _replay(
    trades,
    nowMs,
    null,
    observe: (at, positions) => result[at] = positions,
  );
  return result;
}

typedef Summary = ({
  Position holdings,
  int? value,
  int? unrealized,
  int? combined,
  int? basisPoints,
});
Position _aggregate(Iterable<Position> positions) {
  var all = emptyPosition;
  for (final p in positions) {
    all = (
      mg: _add(all.mg, p.mg),
      cost: _add(all.cost, p.cost),
      realized: _add(all.realized, p.realized),
      purchases: _add(all.purchases, p.purchases),
      proceeds: _add(all.proceeds, p.proceeds),
    );
  }
  return all;
}

int? _liquidation(Position position, int? dealerBuy) {
  if (position.mg == 0) return 0;
  if (dealerBuy == null) return null;
  return roundedProduct(position.mg, positive(dealerBuy), 1000);
}

Summary valuePosition(Position position, int? dealerBuy) =>
    _summarize(position, _liquidation(position, dealerBuy));

Summary value(Map<int, Position> positions, Map<int, int> dealerBuys) {
  final all = _aggregate(positions.values);
  if (positions.entries.any(
    (entry) => entry.value.mg > 0 && dealerBuys[entry.key] == null,
  )) {
    return _summarize(all, null);
  }
  var amount = 0;
  for (final entry in positions.entries) {
    amount = _add(amount, _liquidation(entry.value, dealerBuys[entry.key])!);
  }
  return _summarize(all, amount);
}

Summary _summarize(Position all, int? amount) {
  final u = amount == null ? null : amount - all.cost;
  return (
    holdings: all,
    value: amount,
    unrealized: u,
    combined: u == null ? null : _add(all.realized, u),
    basisPoints: u == null || all.cost == 0
        ? null
        : roundedProduct(u, 10000, all.cost),
  );
}
