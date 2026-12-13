import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/ledger/data/trade_repository.dart';
import 'package:gold_tracker/features/ledger/domain/replay.dart';

const _firstInstant = 1700000000000;
const _createdAt = _firstInstant + 1;
const _correctedAt = _firstInstant + 2;
const _secondPurchase = _firstInstant + 10;
const _saleInstant = _firstInstant + 20;
const _resetBeforeSeed = bool.fromEnvironment('GOLD_T31_RESET');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox.shrink());
  debugPrintSynchronously('GOLD_T31_BOOT');
  try {
    final folder = Directory(
      '${(await getApplicationSupportDirectory()).path}/t31_offline_trade_probe',
    );
    await folder.create(recursive: true);
    final path = '${folder.path}/journey.db';
    final databaseFile = File(path);
    if (_resetBeforeSeed && await databaseFile.exists()) {
      await databaseFactory.deleteDatabase(path);
    }
    if (!await databaseFile.exists()) {
      await _seed(path);
      debugPrintSynchronously('GOLD_T31_SEED_OK');
      return;
    }
    await _verify(path);
    debugPrintSynchronously('GOLD_T31_RELAUNCH_OK');
    debugPrintSynchronously('GOLD_T31_VERIFY_OK');
  } catch (error, stack) {
    debugPrintSynchronously('GOLD_T31_FAILED: $error');
    debugPrintSynchronously('$stack');
    rethrow;
  }
}

TradeDraft _draft({
  required Kind kind,
  required int mg,
  required int input,
  required InputMode mode,
  required int time,
}) => (timeMs: time, kind: kind, karat: 24, mg: mg, input: input, mode: mode);

Future<void> _seed(String path) async {
  var now = _createdAt;
  final database = GoldDatabase(factory: databaseFactory, path: path);
  final repository = TradeRepository(database, nowMs: () => now);
  try {
    if ((await repository.load()).records.isNotEmpty) {
      throw StateError('isolated database was not empty at seed');
    }
    final bought = await repository.apply(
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
    if (bought.positions[24]!.cost != 3000000) {
      throw StateError('initial purchase mismatch');
    }

    now = _correctedAt;
    final corrected = await repository.apply(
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
    if (corrected.records.single.trade.id != 1 ||
        corrected.records.single.createdAtMs != _createdAt ||
        corrected.records.single.updatedAtMs != _correctedAt ||
        corrected.positions[24]!.cost != 3250000) {
      throw StateError('stable-ID correction mismatch');
    }

    now = _secondPurchase;
    final expanded = await repository.apply(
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
    if (expanded.positions[24]!.mg != 10000 ||
        expanded.positions[24]!.cost != 6750000) {
      throw StateError('second purchase mismatch');
    }

    now = _saleInstant;
    final sale = await repository.apply(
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
    _checkPosition(sale.positions[24]!);
    final db = await database.open();
    if ((await db.query('quote_sets')).isNotEmpty ||
        (await db.query('gold_prices')).isNotEmpty) {
      throw StateError('offline probe unexpectedly has market quotes');
    }
  } finally {
    await database.close();
  }
}

Future<void> _verify(String path) async {
  final database = GoldDatabase(factory: databaseFactory, path: path);
  final repository = TradeRepository(database, nowMs: () => _saleInstant + 1);
  try {
    final ledger = await repository.load();
    if (ledger.records.map((record) => record.trade.id).join(',') != '1,2,3' ||
        ledger.records.map((record) => record.trade.kind).join(',') !=
            'buy,buy,sell') {
      throw StateError('reopened trade history mismatch');
    }
    final correction = ledger.records.first;
    if (correction.note != 'corrected receipt' ||
        correction.createdAtMs != _createdAt ||
        correction.updatedAtMs != _correctedAt ||
        correction.trade.total != 3250000) {
      throw StateError('reopened correction mismatch');
    }
    _checkPosition(ledger.positions[24]!);
    final detail = await repository.detail(3);
    if (detail.effect.allocatedCost != 2025000 ||
        detail.effect.saleDelta != 375000) {
      throw StateError('reopened sale allocation mismatch');
    }
    final db = await database.open();
    if ((await db.query('quote_sets')).isNotEmpty ||
        (await db.query('gold_prices')).isNotEmpty) {
      throw StateError('offline probe unexpectedly has market quotes');
    }
  } finally {
    await database.close();
  }
}

void _checkPosition(Position position) {
  if (position.mg != 7000 ||
      position.cost != 4725000 ||
      position.realized != 375000 ||
      position.purchases != 6750000 ||
      position.proceeds != 2400000 ||
      position.realized !=
          position.proceeds - position.purchases + position.cost) {
    throw StateError('offline ledger balance identity mismatch');
  }
}
