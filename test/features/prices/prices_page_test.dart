import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/ledger/application/ledger_controller.dart';
import 'package:gold_tracker/features/ledger/data/trade_record.dart';
import 'package:gold_tracker/features/ledger/data/trade_repository.dart';
import 'package:gold_tracker/features/ledger/domain/replay.dart';
import 'package:gold_tracker/features/portfolio/presentation/home.dart';
import 'package:gold_tracker/features/prices/application/refresh_controller.dart';
import 'package:gold_tracker/features/prices/data/quote_repository.dart';
import 'package:gold_tracker/features/prices/domain/quote_set.dart';
import 'package:gold_tracker/features/prices/presentation/prices.dart';
import 'package:gold_tracker/features/settings/application/preferences.dart';
import 'package:gold_tracker/features/settings/data/settings_repository.dart';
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

  testWidgets(
    'injected batch drives Prices rows and Home valuation identically',
    (tester) async {
      final set = QuoteSet(
        source: QuoteSource.daleelak,
        fetchedAtMs: 4500,
        prices: {
          24: (
            dealer: 'Dealer',
            quotedAtMs: 4000,
            buy: 680000,
            sell: 695000,
            stale: false,
          ),
          21: (
            dealer: 'Dealer',
            quotedAtMs: 4000,
            buy: 590000,
            sell: 600000,
            stale: false,
          ),
          18: (
            dealer: 'Dealer',
            quotedAtMs: 4000,
            buy: 505000,
            sell: 515000,
            stale: false,
          ),
        },
      );
      final record = TradeRecord.fromRow({
        'id': 1,
        'kind': 'buy',
        'karat': 24,
        'weight_mg': 5000,
        'total_piastres': 3000000,
        'input_mode': 'per_gram',
        'input_price_piastres': 600000,
        'occurred_at_utc': 1000,
        'note': null,
        'created_at_utc': 1000,
        'updated_at_utc': 1000,
      });
      Widget app(Widget page) => ProviderScope(
        overrides: [
          quotesProvider.overrideWithBuild((ref, _) async => set),
          ledgerProvider.overrideWithBuild(
            (ref, _) async => (
              revision: 0,
              records: [record],
              positions: replay([record.trade], nowMs: 5000),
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
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: const [Locale('en')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: page,
        ),
      );

      await tester.pumpWidget(app(const PricesPage()));
      await tester.pumpAndSettle();
      // Attribution, freshness and both dealer sides come from the batch.
      expect(find.textContaining('daleelak'), findsOneWidget);
      expect(find.textContaining('6,800.00'), findsOneWidget);
      expect(find.textContaining('6,950.00'), findsOneWidget);

      await tester.pumpWidget(app(const HomePage()));
      await tester.pumpAndSettle();
      // 5 g held at the injected 6,800 EGP/g dealer buy values at 34,000 EGP,
      // the same observation the Prices page just displayed.
      expect(find.textContaining('34,000.00'), findsWidgets);
      expect(find.textContaining('+4,000.00'), findsWidgets);
    },
  );
}
