import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/app/app.dart';
import 'package:gold_tracker/features/settings/data/settings_repository.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets(
    'Home, Prices and Profile render in RTL at narrow width and large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      final container = createAppContainer(
        onboardingComplete: true,
        repository: MemorySettingsRepository(
          const PreferencesSnapshot(
            locale: Locale('ar'),
            themeMode: ThemeMode.system,
            onboardingStep: 0,
            onboardingComplete: true,
          ),
        ),
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: GoldApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(2)),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final home = find.byKey(const ValueKey('home-summary'));
      expect(home, findsOneWidget);
      expect(Directionality.of(tester.element(home)), TextDirection.rtl);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('tab-0')));
      await tester.pumpAndSettle();
      final prices = find.byKey(const ValueKey('tab-page-prices'));
      expect(prices, findsOneWidget);
      expect(Directionality.of(tester.element(prices)), TextDirection.rtl);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('tab-4')));
      await tester.pumpAndSettle();
      final profile = find.byKey(const ValueKey('tab-page-profile'));
      expect(profile, findsOneWidget);
      expect(Directionality.of(tester.element(profile)), TextDirection.rtl);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );
}
