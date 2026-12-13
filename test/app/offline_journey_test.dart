import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/ledger/application/ledger_controller.dart';
import 'package:gold_tracker/features/ledger/domain/replay.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _firstInstant = 1700000000000;
const _purchaseCreated = _firstInstant + 1;
const _correctionAt = _firstInstant + 2;
const _secondPurchase = _firstInstant + 10;
const _saleInstant = _firstInstant + 20;

TradeDraft _draft({
  required Kind kind,
  required int mg,
  required int input,
  required InputMode mode,
  required int time,
}) => (timeMs: time, kind: kind, karat: 24, mg: mg, input: input, mode: mode);

void main() {
  sqfliteFfiInit();

  test('offline purchase, correction, sale, close and reopen retain ledger identity', () async {
    final directory = await Directory.systemTemp.createTemp(
      'gold_offline_journey_',
    );
    final path = '${directory.path}/journey.db';
    var now = _purchaseCreated;

    GoldDatabase openDatabase() =>
        GoldDatabase(factory: databaseFactoryFfi, path: path);
    ProviderContainer openContainer(GoldDatabase database) => ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database),
        clockProvider.overrideWithValue(() => now),
      ],
    );

    var database = openDatabase();
    var container = openContainer(database);
    try {
      final controller = container.read(ledgerProvider.notifier);
      expect((await container.read(ledgerProvider.future)).records, isEmpty);
      expect(
        await _quoteSetCount(database),
        0,
        reason: 'the journey does not depend on a network quote',
      );

      final bought = await controller.apply(
        Mutation.add(
          _draft(
            kind: Kind.buy,
            mg: 5000,
            input: 3000000,
            mode: InputMode.total,
            time: _firstInstant,
          ),
          note: 'initial entry',
        ),
        expectedRevision: 0,
      );
      expect(bought.records.single.trade.total, 3000000);
      expect(bought.positions[24]!.cost, 3000000);

      now = _correctionAt;
      final corrected = await controller.apply(
        Mutation.edit(
          1,
          _draft(
            kind: Kind.buy,
            mg: 5000,
            input: 3250000,
            mode: InputMode.total,
            time: _firstInstant,
          ),
          note: 'corrected receipt',
        ),
        expectedRevision: 1,
      );
      expect(
        corrected.records.single.trade.id,
        1,
        reason: 'correction preserves the stable trade ID',
      );
      expect(corrected.records.single.createdAtMs, _purchaseCreated);
      expect(corrected.records.single.updatedAtMs, _correctionAt);
      expect(corrected.positions[24]!.cost, 3250000);

      now = _secondPurchase;
      final expanded = await controller.apply(
        Mutation.add(
          _draft(
            kind: Kind.buy,
            mg: 5000,
            input: 700000,
            mode: InputMode.perGram,
            time: _secondPurchase,
          ),
        ),
        expectedRevision: 2,
      );
      expect(expanded.positions[24]!.mg, 10000);
      expect(expanded.positions[24]!.cost, 6750000);

      now = _saleInstant;
      final sale = await controller.apply(
        Mutation.add(
          _draft(
            kind: Kind.sell,
            mg: 3000,
            input: 800000,
            mode: InputMode.perGram,
            time: _saleInstant,
          ),
        ),
        expectedRevision: 3,
      );
      final position = sale.positions[24]!;
      expect(position.mg, 7000);
      expect(position.cost, 4725000);
      expect(position.realized, 375000);
      expect(position.purchases, 6750000);
      expect(position.proceeds, 2400000);
      expect(
        position.realized,
        position.proceeds - position.purchases + position.cost,
      );
      expect(
        (await container.read(ledgerProvider.future)).records,
        hasLength(3),
      );
    } finally {
      container.dispose();
      await database.close();
    }

    now = _saleInstant + 1;
    database = openDatabase();
    container = openContainer(database);
    try {
      final reopened = await container.read(ledgerProvider.future);
      expect(reopened.records.map((r) => r.trade.id), [1, 2, 3]);
      expect(reopened.records.map((r) => r.trade.kind), [
        Kind.buy,
        Kind.buy,
        Kind.sell,
      ]);
      expect(reopened.records.first.note, 'corrected receipt');
      expect(reopened.records.first.createdAtMs, _purchaseCreated);
      expect(reopened.records.first.updatedAtMs, _correctionAt);
      expect(reopened.positions[24]!.mg, 7000);
      expect(reopened.positions[24]!.cost, 4725000);
      expect(reopened.positions[24]!.realized, 375000);
      final totals = container.read(portfolioProvider).requireValue;
      expect(totals.value, isNull, reason: 'no quote is available offline');
      expect(totals.unrealized, isNull);
      expect(
        totals.holdings,
        reopened.positions.values.fold(
          emptyPosition,
          (all, p) => (
            mg: all.mg + p.mg,
            cost: all.cost + p.cost,
            realized: all.realized + p.realized,
            purchases: all.purchases + p.purchases,
            proceeds: all.proceeds + p.proceeds,
          ),
        ),
      );
      expect(await _quoteSetCount(database), 0);
    } finally {
      container.dispose();
      await database.close();
      await directory.delete(recursive: true);
    }
  });
}

Future<int> _quoteSetCount(GoldDatabase database) async =>
    (await (await database.open()).query('quote_sets')).length;
