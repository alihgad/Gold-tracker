import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/ledger/data/trade_repository.dart';
import 'package:gold_tracker/features/ledger/domain/replay.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/persistence_cases.dart' show draft, tradeTime;

const relaunchDatabaseName = 't17_process_relaunch_test.db';

Future<String> relaunchDatabasePath() async =>
    '${await databaseFactory.getDatabasesPath()}/$relaunchDatabaseName';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('seed isolated database before a full app process restart', (
    tester,
  ) async {
    await tester.runAsync(seedLedgerRelaunch);
  });
}

Future<void> seedLedgerRelaunch() async {
  final path = await relaunchDatabasePath();
  await databaseFactory.deleteDatabase(path);
  final database = GoldDatabase(factory: databaseFactory, path: path);
  final repository = TradeRepository(database, nowMs: () => tradeTime + 20);
  try {
    await repository.load();
    await repository.apply(Mutation.add(draft()), expectedRevision: 0);
  } finally {
    await database.close();
  }
  debugPrint('GOLD_T17_SEED_OK');
}
