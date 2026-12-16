import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/app/app.dart';
import 'package:gold_tracker/app/router.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('deep links wait behind onboarding and discard private params', (
    tester,
  ) async {
    final container = createAppContainer(
      initialRoute: '/transactions/42?amount=secret',
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const GoldApp()),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('welcome-page')), findsOneWidget);
    expect(find.text('secret'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });

  testWidgets(
    'five tabs retain their route and settings returns to selected tab',
    (tester) async {
      final container = createAppContainer(onboardingComplete: true);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const GoldApp()),
      );
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('tab-page-home')), findsOneWidget);
      for (var i = 0; i < 5; i++) {
        expect(find.byKey(ValueKey('tab-$i')), findsOneWidget);
      }

      await tester.tap(find.byKey(const ValueKey('tab-1')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('tab-page-transactions')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('settings-open')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('settings-page')), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('tab-page-transactions')),
        findsOneWidget,
      );
      unawaited(container.read(appRouterProvider).push('/transactions/42'));
      await tester.pumpAndSettle();
      expect(find.text('Transaction no longer available'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('tab-page-transactions')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('tab-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-1')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('tab-page-transactions')),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    },
  );

  testWidgets('narrow layout keeps five fixed destinations visible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    final container = createAppContainer(onboardingComplete: true);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const GoldApp()),
    );
    await tester.pump();
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      final destination = find.byKey(ValueKey('tab-$i'));
      expect(destination, findsOneWidget);
      expect(tester.getRect(destination).left, greaterThanOrEqualTo(0));
      expect(tester.getRect(destination).right, lessThanOrEqualTo(320));
      expect(tester.getRect(destination).width, closeTo(64, 0.1));
    }
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('gold-nav-bar')),
        matching: find.byType(SingleChildScrollView),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });
}
