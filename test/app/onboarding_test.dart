import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/app/app.dart';
import 'package:gold_tracker/features/settings/data/settings_repository.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('step and optional name resume after app restart', (
    tester,
  ) async {
    final repository = MemorySettingsRepository(
      const PreferencesSnapshot(
        locale: Locale('en'),
        themeMode: ThemeMode.system,
        onboardingStep: 0,
        onboardingComplete: false,
      ),
    );
    var container = createAppContainer(repository: repository);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const GoldApp()),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Step 1 of 2'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-camera')), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-gallery')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('onboarding-name')),
      'Mona',
    );
    await tester.pump();
    expect(repository.value.profileName, 'Mona');

    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    container = createAppContainer(repository: repository);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const GoldApp()),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Step 2 of 2'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('onboarding-name')))
          .initialValue,
      'Mona',
    );

    await tester.tap(find.byKey(const ValueKey('onboarding-skip')));
    await tester.pumpAndSettle();
    expect(repository.value.onboardingComplete, isTrue);
    expect(repository.value.profileName, 'Mona');
    expect(find.byKey(const ValueKey('tab-page-home')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });

  testWidgets('skip completes onboarding and restart opens Home', (
    tester,
  ) async {
    final repository = MemorySettingsRepository(
      const PreferencesSnapshot(
        locale: Locale('en'),
        themeMode: ThemeMode.system,
        onboardingStep: 0,
        onboardingComplete: false,
      ),
    );
    var container = createAppContainer(repository: repository);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const GoldApp()),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('onboarding-skip')));
    await tester.pumpAndSettle();
    expect(repository.value.onboardingComplete, isTrue);
    expect(find.byKey(const ValueKey('tab-page-home')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    container = createAppContainer(repository: repository);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const GoldApp()),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('welcome-page')), findsNothing);
    expect(find.byKey(const ValueKey('tab-page-home')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });
}
