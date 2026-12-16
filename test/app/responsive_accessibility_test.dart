import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/app/app.dart';
import 'package:gold_tracker/features/settings/data/settings_repository.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets(
    'settings and profile fit RTL/LTR, themes, widths and 200% text',
    (tester) async {
      for (final width in [320.0, 600.0]) {
        for (final language in ['en', 'ar']) {
          for (final mode in ThemeMode.values) {
            tester.view.physicalSize = Size(width, 900);
            tester.view.devicePixelRatio = 1;
            tester.platformDispatcher.platformBrightnessTestValue =
                Brightness.light;
            final container = createAppContainer(
              onboardingComplete: true,
              repository: MemorySettingsRepository(
                PreferencesSnapshot(
                  locale: Locale(language),
                  themeMode: mode,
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
            for (var i = 0; i < 5; i++) {
              final destination = find.byKey(ValueKey('tab-$i'));
              expect(destination, findsOneWidget);
              expect(tester.getRect(destination).left, greaterThanOrEqualTo(0));
              expect(
                tester.getRect(destination).right,
                lessThanOrEqualTo(width),
              );
              expect(tester.getRect(destination).width, closeTo(width / 5, 1));
            }
            expect(
              find.descendant(
                of: find.byKey(const ValueKey('gold-nav-bar')),
                matching: find.byType(SingleChildScrollView),
              ),
              findsNothing,
            );
            await tester.tap(find.byKey(const ValueKey('settings-open')));
            await tester.pumpAndSettle();
            final settings = find.byKey(const ValueKey('settings-page'));
            expect(
              Directionality.of(tester.element(settings)),
              language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            );
            expect(
              Theme.of(tester.element(settings)).brightness,
              mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
            );
            final scheme = Theme.of(tester.element(settings)).colorScheme;
            expect(
              _contrast(scheme.primary, scheme.onPrimary),
              greaterThanOrEqualTo(4.5),
            );
            expect(
              _contrast(scheme.surface, scheme.onSurface),
              greaterThanOrEqualTo(4.5),
            );
            await tester.tap(find.byKey(const ValueKey('settings-profile')));
            await tester.pumpAndSettle();
            expect(find.byKey(const ValueKey('profile-name')), findsOneWidget);
            expect(
              find.byKey(const ValueKey('profile-gallery')),
              findsOneWidget,
            );
            expect(
              tester.takeException(),
              isNull,
              reason: '$language/$mode at $width logical pixels',
            );
            await tester.pumpWidget(const SizedBox.shrink());
            container.dispose();
          }
        }
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearPlatformBrightnessTestValue();
    },
  );
}

double _contrast(Color first, Color second) {
  final values = [first.computeLuminance(), second.computeLuminance()]..sort();
  return (values[1] + 0.05) / (values[0] + 0.05);
}
