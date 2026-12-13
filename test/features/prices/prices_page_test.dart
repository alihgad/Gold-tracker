import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/prices/application/refresh_controller.dart';
import 'package:gold_tracker/features/prices/data/quote_repository.dart';
import 'package:gold_tracker/features/prices/presentation/prices.dart';
import 'package:gold_tracker/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets(
    'disabled sources show localized unavailable state and attribution',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            quoteRepositoryProvider.overrideWithValue(
              QuoteRepository(
                GoldDatabase(factory: databaseFactoryFfi),
                allowed: const {},
              ),
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PricesPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Price unavailable'), findsOneWidget);
      expect(find.text('Daleelak'), findsOneWidget);
      expect(find.text('Qintar (قنطار)'), findsOneWidget);
    },
  );
}
