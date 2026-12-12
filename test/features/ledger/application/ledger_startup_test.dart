import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/app/app.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/ledger/application/ledger_controller.dart';
import 'package:gold_tracker/features/ledger/presentation/ledger_startup.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  testWidgets('startup shows retry after an open failure and recovers', (
    tester,
  ) async {
    final factory = _StartupFactory();
    final database = GoldDatabase(factory: factory, path: 'ledger.db');
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(database)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: GoldApp(
          locale: const Locale('en'),
          builder: (_, child) => LedgerStartup(child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Track your gold in Egyptian pounds'), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(factory.attempts, 2);
    expect(find.text('Track your gold in Egyptian pounds'), findsOneWidget);
  });
}

final class _StartupFactory implements DatabaseFactory {
  var attempts = 0;

  @override
  Future<Database> openDatabase(
    String path, {
    OpenDatabaseOptions? options,
  }) async {
    if (++attempts == 1) throw StateError('simulated open failure');
    return _EmptyDatabase();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _EmptyDatabase implements Database {
  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async => [];

  @override
  Future<void> close() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
