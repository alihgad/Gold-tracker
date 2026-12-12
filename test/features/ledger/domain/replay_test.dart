import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/core/decimal.dart';
import 'package:gold_tracker/features/ledger/domain/replay.dart';

void main() {
  Trade trade(
    int id,
    int grams,
    int price, {
    int k = 24,
    bool sell = false,
    int? time,
  }) => Trade(
    id,
    time ?? id,
    sell ? Kind.sell : Kind.buy,
    k,
    grams * 1000,
    price * 100,
    InputMode.perGram,
  );
  final sequence = [
    trade(1, 5, 6000),
    trade(2, 5, 7000),
    trade(3, 3, 8000, sell: true),
  ];
  test('partial sale and accounting identity', () {
    final s = value(replay(sequence.reversed), {24: 750000});
    expect(s.holdings, (
      mg: 7000,
      cost: 4550000,
      realized: 450000,
      purchases: 6500000,
      proceeds: 2400000,
    ));
    expect([s.value, s.unrealized, s.combined], [5250000, 700000, 1150000]);
    expect(s.combined, s.holdings.proceeds + s.value! - s.holdings.purchases);
    expect(value(replay(sequence), {}).combined, isNull);
  });
  test('close then reopen', () {
    final closed = [...sequence, trade(4, 7, 7000, sell: true)];
    final s = value(replay(closed), {});
    expect(
      [s.holdings.mg, s.holdings.cost, s.unrealized, s.combined, s.basisPoints],
      [0, 0, 0, 800000, null],
    );
    expect(replay([...closed, trade(5, 1, 5000)])[24]!.cost, 500000);
  });
  test('three karats', () {
    final p = replay([
      trade(1, 5, 7000),
      trade(2, 5, 7200),
      trade(3, 10, 6000, k: 21),
      trade(4, 10, 5000, k: 18),
    ]);
    final s = value(p, {24: 750000, 21: 650000, 18: 530000});
    expect(
      [s.holdings.mg, s.holdings.cost, s.value, s.unrealized, s.basisPoints],
      [30000, 18100000, 19300000, 1200000, 663],
    );
    expect(value(p, {24: 750000}).value, isNull);
  });
  test('localized precision and half-up', () {
    expect(parseAmount('١٫١٢٥', decimals: 3), 1125);
    expect(parseAmount('۶۰۰۰٫۰۱', decimals: 2), 600001);
    expect(roundedProduct(1125, 600001, 1000), 675001);
    expect(roundedProduct(1, 500, 1000), 1);
    expect(
      () => const Trade(1, 0, Kind.buy, 24, 1, 499, InputMode.perGram).total,
      throwsRangeError,
    );
    for (final input in [
      '0',
      '-1',
      '1.123',
      '1e3',
      '1,200',
      '90071992547410',
    ]) {
      expect(() => parseAmount(input, decimals: 2), throwsA(anything));
    }
  });
  test('total cost allocation', () {
    final trades = [
      const Trade(1, 0, Kind.buy, 24, 3000, 10000, InputMode.total),
    ];
    for (final remaining in [6667, 3333, 0]) {
      trades.add(trade(trades.length + 1, 1, 20, sell: true));
      expect(replay(trades)[24]!.cost, remaining);
    }
    expect(replay(trades)[24]!.realized, -4000);
  });
  test('tie order and historical oversell', () {
    final sale = trade(2, 1, 5, time: 1, sell: true);
    expect(replay([sale, trade(1, 1, 10)])[24]!.realized, -500);
    expect(() => replay([sale, trade(3, 1, 10, time: 1)]), throwsStateError);
    expect(() => replay([sale]), throwsStateError);
    expect(() => replay([trade(1, 1, 10, k: 22)]), throwsArgumentError);
  });
}
