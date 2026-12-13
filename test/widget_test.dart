import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/app/app.dart';

import 'support/app_harness.dart';

void main() {
  for (final ar in [false, true]) {
    testWidgets('Welcome screen Arabic = $ar', (tester) async {
      final container = createAppContainer(onboardingComplete: true);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: GoldApp(locale: Locale(ar ? 'ar' : 'en')),
        ),
      );
      await tester.pump();
      await tester.pump();
      final title = find.byKey(const ValueKey('tab-page-home'));
      expect(title, findsOneWidget);
      expect(
        Directionality.of(tester.element(title)),
        ar ? TextDirection.rtl : TextDirection.ltr,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    });
  }
}
