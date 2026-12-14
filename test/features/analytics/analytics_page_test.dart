import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/analytics/domain/timeline.dart';
import 'package:gold_tracker/features/analytics/presentation/analytics.dart';
import 'package:gold_tracker/features/ledger/application/ledger_controller.dart';
import 'package:gold_tracker/features/prices/application/refresh_controller.dart';
import 'package:gold_tracker/features/prices/data/quote_repository.dart';
import 'package:gold_tracker/features/prices/domain/quote_set.dart';
import 'package:gold_tracker/features/settings/application/preferences.dart';
import 'package:gold_tracker/features/settings/data/settings_repository.dart';
import 'package:gold_tracker/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  const start = 1796083200000;
  const dayMs = 86400000;
  const now = start + 4 * dayMs;
  final points = <Point>[
    _point(
      start,
      amount: 500000,
      status: Freshness.fresh,
      realized: 0,
      unrealized: 0,
    ),
    _point(
      start + dayMs,
      amount: 450000,
      status: Freshness.stale,
      realized: 0,
      unrealized: -50000,
    ),
    _point(
      start + 2 * dayMs,
      amount: 600000,
      status: Freshness.fresh,
      realized: 10000,
      unrealized: 10000,
    ),
  ];

  testWidgets(
    'separate charts break value and unrealized series at quote gaps',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(_app(points, now: now, hidden: false));
      await tester.pumpAndSettle();

      final charts = tester
          .widgetList<LineChart>(find.byType(LineChart))
          .toList();
      expect(charts, hasLength(2));
      expect(charts.first.data.lineBarsData.first.spots[1], FlSpot.nullSpot);
      expect(charts.first.data.lineBarsData.last.spots[1].y, 450000);
      expect(charts.last.data.lineBarsData[0].spots[1].y, 0);
      expect(charts.last.data.lineBarsData[1].spots[1], FlSpot.nullSpot);
      expect(tester.takeException(), isNull);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    },
  );

  testWidgets('privacy masking removes chart geometry and hides point values', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app(points, now: now, hidden: true));
    await tester.pumpAndSettle();

    expect(find.byType(LineChart), findsNothing);
    expect(find.textContaining('5,000.00'), findsNothing);
    expect(find.text('••••'), findsNWidgets(2));
    final masks = find.byKey(const ValueKey('analytics-masked-chart'));
    expect(tester.getSemantics(masks.first).label, contains('Hidden'));
    expect(tester.getSemantics(masks.last).label, contains('Hidden'));
    semantics.dispose();
  });

  testWidgets('fresh quotes separated beyond expiry are not connected', (
    tester,
  ) async {
    final separated = [
      _point(
        start,
        amount: 500000,
        status: Freshness.fresh,
        realized: 0,
        unrealized: 0,
      ),
      _point(
        start + dayMs,
        amount: 600000,
        status: Freshness.fresh,
        realized: 0,
        unrealized: 0,
      ),
    ];
    await tester.pumpWidget(_app(separated, now: now, hidden: false));
    await tester.pumpAndSettle();
    final chart = tester.widget<LineChart>(find.byType(LineChart).first);
    expect(chart.data.lineBarsData.first.spots, [
      const FlSpot(0, 500000),
      FlSpot.nullSpot,
      const FlSpot(1, 600000),
    ]);
  });

  testWidgets('range selector reports an empty seven day window', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(points, now: start + 40 * dayMs, hidden: false),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('7 days'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('analytics-no-range')), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
  });
}

Widget _app(List<Point> points, {required int now, required bool hidden}) =>
    ProviderScope(
      overrides: [
        quoteRepositoryProvider.overrideWithValue(
          QuoteRepository(
            GoldDatabase(factory: databaseFactoryFfi),
            allowed: const {},
          ),
        ),
        analyticsPointsProvider.overrideWith((ref) async => points),
        clockProvider.overrideWithValue(() => now),
        preferencesProvider.overrideWithBuild(
          (ref, _) async => PreferencesSnapshot(
            locale: const Locale('en'),
            themeMode: ThemeMode.light,
            onboardingStep: 0,
            onboardingComplete: true,
            hideBalances: hidden,
          ),
        ),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: AnalyticsPage()),
      ),
    );

Point _point(
  int at, {
  required int? amount,
  required Freshness status,
  required int realized,
  required int? unrealized,
}) => (
  at: at,
  setId: null,
  cost: 900000,
  amount: amount,
  realized: realized,
  unrealized: unrealized,
  status: status,
  expires: status == Freshness.fresh
      ? at + const Duration(hours: 2).inMilliseconds
      : null,
  source: QuoteSource.daleelak,
);
