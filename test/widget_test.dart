import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/app/app.dart';

void main() {
  for (final ar in [false, true]) {
    testWidgets('Welcome screen Arabic = $ar', (tester) async {
      await tester.pumpWidget(GoldApp(locale: Locale(ar ? 'ar' : 'en')));
      await tester.pumpAndSettle();
      final title = find.text(ar ? 'متابعة الذهب' : 'Gold Tracker');
      expect(title, findsOneWidget);
      expect(
        Directionality.of(tester.element(title)),
        ar ? TextDirection.rtl : TextDirection.ltr,
      );
    });
  }
}
