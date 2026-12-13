import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/ledger/application/ledger_controller.dart';
import 'package:gold_tracker/features/ledger/domain/replay.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/persistence_cases.dart' show tradeTime;
import 'ledger_relaunch_seed_test.dart' show relaunchDatabasePath;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('providers restore history and totals after process restart', (
    tester,
  ) async {
    await tester.runAsync(verifyLedgerRelaunch);
  });
}

Future<void> verifyLedgerRelaunch() async {
  final path = await relaunchDatabasePath();
  final database = GoldDatabase(factory: databaseFactory, path: path);
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(database),
      clockProvider.overrideWithValue(() => tradeTime + 20),
    ],
  );
  try {
    final ledger = await container.read(ledgerProvider.future);
    final trade = ledger.records.single.trade;
    final totals = container.read(portfolioProvider).requireValue;
    if (trade.kind != Kind.buy ||
        trade.mg != 1000 ||
        trade.total != 650000 ||
        totals.holdings.mg != 1000 ||
        totals.holdings.cost != 650000 ||
        totals.value != null) {
      throw StateError('Relaunch lost the seeded history or totals');
    }
  } finally {
    container.dispose();
    await database.close();
    await databaseFactory.deleteDatabase(path);
  }
  debugPrint('GOLD_T17_RELAUNCH_OK');
}
