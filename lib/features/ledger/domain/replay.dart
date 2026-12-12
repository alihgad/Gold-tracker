import '../../../core/decimal.dart';

enum Kind { buy, sell }

enum InputMode { perGram, total }

class Trade {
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

Map<int, Position> replay(Iterable<Trade> trades) {
  final result = {
    for (final k in [18, 21, 24]) k: emptyPosition,
  };
  final ordered = trades.toList()
    ..sort(
      (a, b) => a.timeMs == b.timeMs
          ? a.id.compareTo(b.id)
          : a.timeMs.compareTo(b.timeMs),
    );
  final ids = <int>{};
  for (final t in ordered) {
    final p = result[t.karat];
    if (p == null || !ids.add(t.id) || t.id <= 0) throw ArgumentError('trade');
    final w = positive(t.mg);
    final total = t.total;
    if (t.kind == Kind.buy) {
      result[t.karat] = (
        mg: _add(p.mg, w),
        cost: _add(p.cost, total),
        realized: p.realized,
        purchases: _add(p.purchases, total),
        proceeds: p.proceeds,
      );
    } else {
      if (w > p.mg) throw StateError('oversell');
      final allocated = w == p.mg ? p.cost : roundedProduct(p.cost, w, p.mg);
      result[t.karat] = (
        mg: p.mg - w,
        cost: p.cost - allocated,
        realized: _add(p.realized, total - allocated),
        purchases: p.purchases,
        proceeds: _add(p.proceeds, total),
      );
    }
  }
  return Map.unmodifiable(result);
}

typedef Summary = ({
  Position holdings,
  int? value,
  int? unrealized,
  int? combined,
  int? basisPoints,
});
Summary value(Map<int, Position> positions, Map<int, int> dealerBuys) {
  var all = emptyPosition;
  int? amount = 0;
  for (final entry in positions.entries) {
    final p = entry.value;
    all = (
      mg: _add(all.mg, p.mg),
      cost: _add(all.cost, p.cost),
      realized: _add(all.realized, p.realized),
      purchases: _add(all.purchases, p.purchases),
      proceeds: _add(all.proceeds, p.proceeds),
    );
    final price = dealerBuys[entry.key];
    if (p.mg > 0 && amount != null) {
      amount = price == null
          ? null
          : _add(amount, roundedProduct(p.mg, positive(price), 1000));
    }
  }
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
