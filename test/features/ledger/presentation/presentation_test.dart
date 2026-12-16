import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/ledger/application/ledger_controller.dart';
import 'package:gold_tracker/features/ledger/data/trade_repository.dart';
import 'package:gold_tracker/features/ledger/data/trade_record.dart';
import 'package:gold_tracker/features/ledger/domain/replay.dart';
import 'package:gold_tracker/features/ledger/presentation/history.dart';
import 'package:gold_tracker/features/ledger/presentation/trade_detail.dart';
import 'package:gold_tracker/features/ledger/presentation/trade_form.dart';
import 'package:gold_tracker/features/ledger/presentation/trade_ui.dart';
import 'package:gold_tracker/features/portfolio/presentation/home.dart';
import 'package:gold_tracker/features/portfolio/presentation/portfolio.dart';
import 'package:gold_tracker/features/prices/application/refresh_controller.dart';
import 'package:gold_tracker/features/prices/data/quote_repository.dart';
import 'package:gold_tracker/features/settings/application/preferences.dart';
import 'package:gold_tracker/features/settings/data/settings_repository.dart';
import 'package:gold_tracker/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  testWidgets(
    'history orders newest tied ID first and filters by both fields',
    (tester) async {
      final records = [
        _record(1, Kind.buy, 24, 5000, 600000, 0),
        _record(2, Kind.sell, 24, 1000, 550000, 1000),
        _record(3, Kind.buy, 21, 2500, 500000, 1000),
      ];
      await tester.pumpWidget(_app(const HistoryPage(), records: records));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('transaction-3')), findsOneWidget);
      expect(find.byKey(const ValueKey('transaction-2')), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('transaction-3'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const ValueKey('transaction-2'))).dy,
        ),
      );
      await tester.tap(find.text('Sell gold').first);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('transaction-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('transaction-1')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('filter-karat-21')));
      await tester.pumpAndSettle();
      expect(find.text('No matching transactions'), findsOneWidget);
    },
  );

  testWidgets('missing detail ID returns to history with a message', (
    tester,
  ) async {
    final (container, database, path, router) = await _realApp(tester);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
      container.dispose();
      await _closeDatabase(tester, database);
      await tester.runAsync(() async {
        try {
          if (await File(path).exists()) await File(path).delete();
        } catch (_) {
          // Locked temp file disposal is best-effort (see double-tap test).
        }
      });
    });
    router.push('/transactions/999');
    await _pumpUntil(
      tester,
      find.text('Transaction no longer available'),
    );
    expect(find.text('Transaction no longer available'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('No gold recorded yet'), findsOneWidget);
  });

  testWidgets(
    'trade form clears mode-dependent amount and focuses validation errors',
    (tester) async {
      await tester.pumpWidget(_app(const TradeFormPage(), records: const []));
      await tester.pumpAndSettle();
      final amount = find.byKey(const ValueKey('trade-amount'));
      await tester.enterText(amount, '12.34');
      await tester.tap(find.byKey(const ValueKey('mode-total')));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(amount).controller!.text, isEmpty);
      await tester.tap(find.byKey(const ValueKey('save-trade')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid positive amount'), findsWidgets);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('trade-weight')))
            .focusNode!
            .hasFocus,
        isTrue,
      );
    },
  );

  testWidgets(
    'sale preview uses historical availability and acceptance totals',
    (tester) async {
      final records = [
        _record(1, Kind.buy, 24, 5000, 600000, 0),
        _record(2, Kind.buy, 24, 5000, 700000, 1000),
      ];
      await tester.pumpWidget(
        _app(const TradeFormPage(sell: true), records: records),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('trade-weight')), '3');
      await tester.enterText(
        find.byKey(const ValueKey('trade-amount')),
        '8000',
      );
      await tester.pumpAndSettle();
      expect(find.text('Available weight'), findsOneWidget);
      final l10n = AppLocalizations.of(
        tester.element(find.text('Available weight')),
      )!;
      expect(find.text(l10n.mass(10000)), findsOneWidget);
      // The preview card sits below the fold; scroll it into the viewport
      // cache before asserting its amounts.
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.textContaining('+4,500.00'), findsOneWidget);
    },
  );

  testWidgets(
    'purchase double tap commits once and exact total survives reopen',
    (tester) async {
      final (container, database, path, router) = await _realApp(tester);
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        container.dispose();
        await _closeDatabase(tester, database);
        await tester.runAsync(() async {
          try {
            if (await File(path).exists()) await File(path).delete();
          } catch (_) {
            // A timed-out close can leave the temp file locked on Windows;
            // the OS temp cleanup owns it from there.
          }
        });
      });
      await tester.tap(find.byKey(const ValueKey('real-new-trade')));
      await _pumpUntil(tester, find.byKey(const ValueKey('save-trade')));
      await tester.enterText(find.byKey(const ValueKey('trade-weight')), '5');
      await tester.enterText(
        find.byKey(const ValueKey('trade-amount')),
        '650000',
      );
      await tester.tap(find.byKey(const ValueKey('mode-total')));
      // Switching mode intentionally clears the amount; enter the total after it.
      await tester.enterText(
        find.byKey(const ValueKey('trade-amount')),
        '32500',
      );
      final save = find.byKey(const ValueKey('save-trade'));
      await tester.ensureVisible(save);
      await tester.pump();
      await tester.tap(save);
      await tester.tap(save);
      await _pumpUntil(tester, find.byKey(const ValueKey('real-new-trade')));
      final rows = await tester.runAsync(
        () async => (await database.open()).query('transactions'),
      );
      expect(rows, hasLength(1));
      expect(rows!.single['total_piastres'], 3250000);
      expect(find.byKey(const ValueKey('real-new-trade')), findsOneWidget);
      // The durable row is checked again using a new connection below.
      await _closeDatabase(tester, container.read(databaseProvider));
      final reopened = GoldDatabase(factory: databaseFactoryFfi, path: path);
      final reopenedRows = await tester.runAsync(
        () async => (await reopened.open()).query('transactions'),
      );
      expect(reopenedRows!.single['total_piastres'], 3250000);
      await _closeDatabase(tester, reopened);
    },
  );

  testWidgets(
    'delete cancel preserves row and valid karat edit keeps identity',
    (tester) async {
      final path = _databasePath('trade_edit');
      final database = GoldDatabase(factory: databaseFactoryFfi, path: path);
      await tester.runAsync(
        () => TradeRepository(database, nowMs: () => 5000).apply(
          Mutation.add((
            timeMs: 1000,
            kind: Kind.buy,
            karat: 24,
            mg: 5000,
            input: 650000,
            mode: InputMode.perGram,
          )),
          expectedRevision: 0,
        ),
      );
      final initial = (await tester.runAsync(
        () => TradeRepository(database, nowMs: () => 6000).load(),
      ))!;
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(database),
          ledgerProvider.overrideWithBuild((ref, _) async => initial),
          preferencesProvider.overrideWithBuild(
            (ref, _) async => const PreferencesSnapshot(
              locale: Locale('en'),
              themeMode: ThemeMode.system,
              onboardingStep: 0,
              onboardingComplete: true,
              hideBalances: false,
            ),
          ),
          clockProvider.overrideWithValue(() => 6000),
        ],
      );
      final router = _tradeRouter();
      await container.read(ledgerProvider.future);
      await container.read(preferencesProvider.future);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: _routerApp(router),
        ),
      );
      await _pumpUntil(tester, find.byKey(const ValueKey('real-new-trade')));
      router.push('/transactions/1');
      await _pumpUntil(tester, find.byTooltip('Delete'));
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(
        await tester.runAsync(
          () async => (await database.open()).query('transactions'),
        ),
        hasLength(1),
      );

      await tester.tap(find.byTooltip('Edit'));
      await _pumpUntil(tester, find.byKey(const ValueKey('save-trade')));
      await tester.tap(find.byKey(const ValueKey('karat-21')));
      final save = find.byKey(const ValueKey('save-trade'));
      await tester.ensureVisible(save);
      await tester.pump();
      await tester.tap(save);
      await _pumpUntil(tester, find.byTooltip('Edit'));
      final row = (await tester.runAsync(
        () async => (await database.open()).query('transactions'),
      ))!.single;
      expect(row['id'], 1);
      expect(row['karat'], 21);
      expect(row['created_at_utc'], 5000);
      expect(row['updated_at_utc'], 6000);
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
      container.dispose();
      await _closeDatabase(tester, database);
      await tester.runAsync(() async {
        try {
          await File(path).delete();
        } catch (_) {
          // See the double-tap teardown: a locked temp file is disposable.
        }
      });
    },
  );

  testWidgets(
    'portfolio retains realized loss and marks unquoted holding unavailable',
    (tester) async {
      final records = [
        _record(1, Kind.buy, 24, 2000, 70000, 0),
        _record(2, Kind.sell, 24, 1000, 50000, 1000),
      ];
      await tester.pumpWidget(_app(const PortfolioPage(), records: records));
      await tester.pumpAndSettle();
      expect(find.text('Price unavailable'), findsWidgets);
      expect(find.textContaining('-200.00'), findsWidgets);
      // Summary hero and the held-karat card both label their value.
      expect(find.text('Estimated sale value'), findsWidgets);
    },
  );

  testWidgets(
    'empty and fully sold portfolios keep zero valuation and realized loss',
    (tester) async {
      await tester.pumpWidget(_app(const PortfolioPage(), records: const []));
      await tester.pumpAndSettle();
      expect(find.text('No gold recorded yet'), findsOneWidget);
      expect(find.text('Estimated sale value'), findsOneWidget);
      expect(find.textContaining('0.00'), findsWidgets);

      final soldAtLoss = [
        _record(1, Kind.buy, 24, 1000, 70000, 0),
        _record(2, Kind.sell, 24, 1000, 50000, 1000),
      ];
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(_app(const PortfolioPage(), records: soldAtLoss));
      await tester.pumpAndSettle();
      expect(find.text('Sold in full'), findsOneWidget);
      expect(find.textContaining('-200.00'), findsWidgets);
    },
  );

  testWidgets(
    'sell stays available after complete liquidation for historical sales',
    (tester) async {
      final records = [
        _record(1, Kind.buy, 24, 1000, 70000, 0),
        _record(2, Kind.sell, 24, 1000, 80000, 1000),
      ];
      await tester.pumpWidget(_app(const HomePage(), records: records));
      await tester.pumpAndSettle();
      final sell = tester.widget<OutlinedButton>(
        find.byKey(const ValueKey('new-sell')),
      );
      expect(sell.onPressed, isNotNull);
    },
  );
}

Widget _app(Widget child, {required List<TradeRecord> records}) {
  final trades = records.map((record) => record.trade).toList();
  final positions = replay(trades, nowMs: 5000);
  return ProviderScope(
    overrides: [
      ledgerProvider.overrideWithBuild(
        (ref, _) async => (revision: 0, records: records, positions: positions),
      ),
      preferencesProvider.overrideWithBuild(
        (ref, _) async => const PreferencesSnapshot(
          locale: Locale('en'),
          themeMode: ThemeMode.system,
          onboardingStep: 0,
          onboardingComplete: true,
          hideBalances: false,
        ),
      ),
      dealerBuysProvider.overrideWithValue(const <int, int>{}),
      quoteRepositoryProvider.overrideWithValue(
        QuoteRepository(
          GoldDatabase(factory: databaseFactoryFfi),
          allowed: const {},
        ),
      ),
      clockProvider.overrideWithValue(() => 5000),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

Widget _routerApp(GoRouter router) => MaterialApp.router(
  locale: const Locale('en'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  routerConfig: router,
);

GoRouter _tradeRouter() => GoRouter(
  initialLocation: '/test-home',
  routes: [
    GoRoute(
      path: '/test-home',
      builder: (context, state) => Scaffold(
        body: Center(
          child: FilledButton(
            key: const ValueKey('real-new-trade'),
            onPressed: () => context.push('/trade/new'),
            child: const Text('New trade'),
          ),
        ),
      ),
    ),
    GoRoute(
      path: '/trade/new',
      builder: (context, state) => const TradeFormPage(),
    ),
    GoRoute(
      path: '/transactions/:id',
      builder: (context, state) =>
          TransactionDetailPage(transactionId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/trade/:id/edit',
      builder: (context, state) =>
          TradeFormPage(transactionId: state.pathParameters['id']),
    ),
    GoRoute(
      path: '/transactions',
      // The real route lives inside the shell Scaffold; mirror that here so
      // Material widgets (ChoiceChip) have the required ancestor.
      builder: (context, state) => const Scaffold(body: HistoryPage()),
    ),
  ],
);

/// Closes a database without letting a lost FFI reply hang the test: the
/// isolate-backed factory's close reply can fail to arrive inside the
/// fake-async zone, so bound the wait in real async and move on.
Future<void> _closeDatabase(WidgetTester tester, GoldDatabase database) async {
  await tester.runAsync(() async {
    try {
      await database.close().timeout(const Duration(seconds: 5));
    } catch (_) {
      // Timed out or failed: reopening and teardown must still proceed.
    }
  });
}

Future<void> _pumpUntil(WidgetTester tester, Finder target) async {
  // Fake pumps first: navigation waits resolve entirely in the fake zone.
  for (var i = 0; i < 50 && target.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  if (target.evaluate().isEmpty) {
    // sqflite_ffi completes work on a real isolate. Fake-async pumps alone
    // only flush fake microtasks, so those replies never arrive and a save
    // stays pending forever. One longer real-async window lets the isolate
    // drain; the pumps after it flush the continuations (for example the
    // save handler popping back to the previous route).
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    for (var i = 0; i < 50 && target.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  expect(target, findsOneWidget);
}

Future<(ProviderContainer, GoldDatabase, String, GoRouter)> _realApp(
  WidgetTester tester,
) async {
  final path = _databasePath('trade_form');
  final database = GoldDatabase(factory: databaseFactoryFfi, path: path);
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(database),
      ledgerProvider.overrideWithBuild(
        (ref, _) async => (
          revision: 0,
          records: <TradeRecord>[],
          positions: <int, Position>{},
        ),
      ),
      preferencesProvider.overrideWithBuild(
        (ref, _) async => const PreferencesSnapshot(
          locale: Locale('en'),
          themeMode: ThemeMode.system,
          onboardingStep: 0,
          onboardingComplete: true,
          hideBalances: false,
        ),
      ),
      clockProvider.overrideWithValue(() => 5000),
    ],
  );
  await container.read(preferencesProvider.future);
  final router = _tradeRouter();
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: _routerApp(router)),
  );
  await _pumpUntil(tester, find.byKey(const ValueKey('real-new-trade')));
  return (container, database, path, router);
}

String _databasePath(String name) =>
    '${Directory.systemTemp.path}${Platform.pathSeparator}'
    'gold_${name}_${DateTime.now().microsecondsSinceEpoch}.db';

TradeRecord _record(int id, Kind kind, int karat, int mg, int input, int at) =>
    TradeRecord.fromRow({
      'id': id,
      'kind': kind.name,
      'karat': karat,
      'weight_mg': mg,
      'total_piastres': kind == Kind.buy
          ? input * mg ~/ 1000
          : input * mg ~/ 1000,
      'input_mode': 'per_gram',
      'input_price_piastres': input,
      'occurred_at_utc': at,
      'note': null,
      'created_at_utc': at,
      'updated_at_utc': at,
    });
