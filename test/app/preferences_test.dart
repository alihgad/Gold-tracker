import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/app/app.dart';
import 'package:gold_tracker/features/settings/application/preferences.dart';
import 'package:gold_tracker/l10n/app_localizations.dart';
import 'package:gold_tracker/shared/amount_text.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('locale and theme choices apply immediately', (tester) async {
    final container = createAppContainer(onboardingComplete: true);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const GoldApp()),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('settings-open')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('settings-page')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('language-ar')));
    await tester.pumpAndSettle();
    final settings = find.byKey(const ValueKey('settings-page'));
    expect(Directionality.of(tester.element(settings)), TextDirection.rtl);

    await tester.tap(find.byKey(const ValueKey('theme-dark')));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(settings)).brightness, Brightness.dark);

    await tester.tap(find.byKey(const ValueKey('theme-system')));
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(settings)).brightness, Brightness.dark);
    tester.platformDispatcher.clearPlatformBrightnessTestValue();

    await tester.tap(find.byKey(const ValueKey('settings-profile')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-camera')), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-gallery')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('profile-name')), 'Mona');
    await tester.tap(find.byKey(const ValueKey('profile-save')));
    await tester.pumpAndSettle();
    expect(
      container.read(preferencesProvider).requireValue.profileName,
      'Mona',
    );
    // Profile is now a top-level tab (reached with go()), not a page
    // pushed over Settings, so system back at the tab root stays there
    // instead of returning to Settings.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('tab-page-profile')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });

  testWidgets('privacy toggle persists and masks visible and semantic value', (
    tester,
  ) async {
    final container = createAppContainer(onboardingComplete: true);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const GoldApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('privacy-toggle')));
    await tester.pumpAndSettle();
    expect(
      container.read(preferencesProvider).requireValue.hideBalances,
      isTrue,
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: AmountText('EGP 12,345.67')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('EGP 12,345.67'), findsNothing);
    expect(find.text('••••'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('masked-amount'))).label,
      'Hidden',
    );

    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    semantics.dispose();
  });
}
