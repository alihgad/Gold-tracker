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
    final before = replay(sequence.take(2))[24]!;
    expect(
      [before.mg, before.cost, before.averageCostPerGram],
      [10000, 6500000, 650000],
    );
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
  test('per-gram entry rounds fractional weights and rejects zero totals', () {
    expect(
      const Trade(1, 0, Kind.buy, 24, 1125, 600001, InputMode.perGram).total,
      675001,
    );
    expect(const Trade(1, 0, Kind.buy, 24, 1, 500, InputMode.perGram).total, 1);
    expect(
      () => const Trade(1, 0, Kind.buy, 24, 1, 499, InputMode.perGram).total,
      throwsRangeError,
    );
  });
  test('total cost allocation', () {
    final trades = [
      const Trade(1, 0, Kind.buy, 24, 3000, 10000, InputMode.total),
    ];
    var previousCost = 10000;
    final allocated = <int>[];
    expect(trades.single.total, 10000);
    for (final remaining in [6667, 3333, 0]) {
      trades.add(trade(trades.length + 1, 1, 20, sell: true));
      final cost = replay(trades)[24]!.cost;
      expect(cost, remaining);
      allocated.add(previousCost - cost);
      previousCost = cost;
    }
    expect(allocated, [3333, 3334, 3333]);
    expect(replay(trades)[24]!.realized, -4000);
  });
  test('tie order and historical oversell', () {
    final sale = trade(2, 1, 5, time: 1, sell: true);
    expect(replay([sale, trade(1, 1, 10)])[24]!.realized, -500);
    expect(() => replay([sale, trade(3, 1, 10, time: 1)]), throwsStateError);
    expect(() => replay([sale]), throwsStateError);
    expect(() => replay([trade(1, 1, 10, k: 22)]), throwsArgumentError);
  });

  test(
    'validates IDs, UTC instants, inputs and immutable position snapshots',
    () {
      final buy = trade(1, 1, 10, time: 0);
      final sell = trade(2, 1, 20, time: 0, sell: true);
      final positions = replay([sell, buy], nowMs: 0);
      expect(positions, replay([buy, sell], nowMs: 0));
      expect(positions.keys, unorderedEquals([18, 21, 24]));
      expect(() => positions[24] = emptyPosition, throwsUnsupportedError);
      expect(() => replay([buy, trade(1, 1, 20, k: 18)]), throwsArgumentError);
      expect(() => replay([trade(0, 1, 10)]), throwsArgumentError);
      expect(() => replay([trade(1, 1, 10, time: -1)]), throwsRangeError);
      expect(() => replay([trade(1, 1, 10)], nowMs: 0), throwsRangeError);
      expect(() => replay([trade(1, 0, 10)]), throwsRangeError);
      expect(() => replay([trade(1, 1, -10)]), throwsRangeError);
      expect(
        () => replay([
          const Trade(1, 0, Kind.buy, 24, maxAmount + 1, 1, InputMode.total),
        ]),
        throwsRangeError,
      );
    },
  );

  test('rejects cross-karat overflow even at a historical prefix', () {
    const large = Trade(1, 0, Kind.buy, 24, maxAmount, 1, InputMode.total);
    const small = Trade(2, 0, Kind.buy, 18, 1, 1, InputMode.total);
    const close = Trade(3, 0, Kind.sell, 18, 1, 1, InputMode.total);
    expect(() => replay([large, small, close]), throwsRangeError);
    expect(
      () => replay([
        const Trade(1, 0, Kind.buy, 24, 1, maxAmount, InputMode.total),
        small,
      ]),
      throwsRangeError,
    );
  });

  test(
    'loss, liquidation and repurchase preserve all accounting identities',
    () {
      final trades = [
        const Trade(1, 0, Kind.buy, 24, 2000, 20000, InputMode.total),
        trade(2, 1, 80, sell: true),
        trade(3, 1, 110, sell: true),
        trade(4, 1, 75),
      ];
      for (var i = 0; i <= trades.length; i++) {
        final positions = replay(trades.take(i).toList().reversed);
        expect(positions, replay(trades.take(i)));
        for (final p in positions.values) {
          expect(p.mg, isNonNegative);
          expect(p.cost, isNonNegative);
          expect(p.realized, p.proceeds - p.purchases + p.cost);
        }
        final s = value(positions, {24: 9000});
        expect(
          s.combined,
          s.holdings.proceeds + s.value! - s.holdings.purchases,
        );
      }
      final partial = value(replay(trades.take(2)), {24: 9000});
      expect(
        [
          partial.holdings.cost,
          partial.holdings.realized,
          partial.value,
          partial.unrealized,
          partial.combined,
          partial.basisPoints,
        ],
        [10000, -2000, 9000, -1000, -3000, -1000],
      );
      expect(replay(trades)[24], (
        mg: 1000,
        cost: 7500,
        realized: -1000,
        purchases: 27500,
        proceeds: 19000,
      ));
    },
  );

  test(
    'rounds each karat, keeps covered valuations, and handles zero cost',
    () {
      final positions = replay([
        const Trade(1, 0, Kind.buy, 24, 2, 1, InputMode.total),
        const Trade(2, 0, Kind.sell, 24, 1, 1, InputMode.total),
        const Trade(3, 0, Kind.buy, 21, 1, 1, InputMode.total),
      ]);
      expect(positions[24], (
        mg: 1,
        cost: 0,
        realized: 0,
        purchases: 1,
        proceeds: 1,
      ));
      expect(valuePosition(positions[24]!, 500).basisPoints, isNull);
      expect(valuePosition(positions[24]!, 500).value, 1);
      expect(value(positions, {24: 500, 21: 500}).value, 2);
      final partial = value(positions, {24: 500});
      expect(
        [
          partial.value,
          partial.unrealized,
          partial.combined,
          partial.basisPoints,
        ],
        [null, null, null, null],
      );
      expect(partial.holdings.proceeds, 1);
      final loss = replay([
        const Trade(1, 0, Kind.buy, 24, 1000, 32, InputMode.total),
      ]);
      expect(value(loss, {24: 31}).basisPoints, -313);
      expect(value(replay([]), {}).value, 0);
      expect(value(replay([]), {}).unrealized, 0);
      expect(emptyPosition.averageCostPerGram, isNull);
    },
  );

  group('historical preview', () {
    TradeDraft draft(Trade trade) => (
      timeMs: trade.timeMs,
      kind: trade.kind,
      karat: trade.karat,
      mg: trade.mg,
      input: trade.input,
      mode: trade.mode,
    );
    final first = trade(1, 1, 100, time: 1);
    final second = trade(2, 1, 200, time: 3);
    final lateSale = trade(3, 1, 180, time: 4, sell: true);
    final earlySale = trade(3, 1, 180, time: 2, sell: true);
    final finalSale = trade(4, 1, 220, time: 5, sell: true);

    test(
      'isolates the candidate sale delta and validates the later suffix',
      () {
        final current = [second, finalSale, first, lateSale];
        expect(replay(current)[24]!.realized, 10000);
        final result = preview(
          current,
          Mutation.edit(3, draft(earlySale)),
          5,
          baseRevision: 7,
        );
        expect(result.effect, (
          availableMg: 1000,
          total: 18000,
          allocatedCost: 10000,
          saleDelta: 8000,
        ));
        expect(result.positions, replay([first, earlySale, second, finalSale]));
        expect(result.positions[24]!.realized, 10000);
        expect(result.baseRevision, 7);
        expect(current, [second, finalSale, first, lateSale]);
        expect(replay([first, second, lateSale])[24]!.cost, 15000);
        expect(replay([first, earlySale, second])[24]!.cost, 20000);
      },
    );

    test(
      'invalid historical insert, edit and removal identify the later sale',
      () {
        final current = [first, earlySale, second, finalSale];
        final original = replay(current);
        for (final proposal in [
          Mutation.edit(1, draft(trade(1, 1, 100, time: 3))),
          const Mutation.remove(1),
          Mutation.add(draft(trade(5, 1, 110, time: 1, sell: true))),
        ]) {
          expect(
            () => preview(current, proposal, 5),
            throwsA(
              isA<Oversell>().having((error) => error.tradeId, 'trade ID', 3),
            ),
          );
          expect(replay(current), original);
          expect(current, [first, earlySale, second, finalSale]);
        }
      },
    );

    test(
      'same-time additions follow existing IDs and a repeated sale fails',
      () {
        final sale = Mutation.add(draft(trade(9, 1, 150, time: 1, sell: true)));
        final result = preview([first], sale, 1, nextId: 9);
        final committed = [first, trade(9, 1, 150, time: 1, sell: true)];
        expect(result.positions, replay(committed));
        expect(
          () => preview(committed, sale, 1),
          throwsA(
            isA<Oversell>().having((error) => error.tradeId, 'trade ID', 10),
          ),
        );
        expect(
          () => preview(committed, sale, 1, nextId: 9),
          throwsArgumentError,
        );
        expect(preview(committed, const Mutation.remove(9), 1).effect, isNull);
      },
    );

    test('changing input mode preserves the new canonical total', () {
      final original = trade(1, 3, 33);
      final edit = draft(
        const Trade(1, 1, Kind.buy, 24, 3000, 10000, InputMode.total),
      );
      final result = preview([original], Mutation.edit(1, edit), 1);
      expect(original.total, 9900);
      expect(result.effect!.total, 10000);
      expect(result.positions[24]!.averageCostPerGram, 3333);
      expect(result.positions[24]!.cost, 10000);
      expect(
        () => preview([original], Mutation.edit(1, edit), 0),
        throwsRangeError,
      );
    });
  });
}
