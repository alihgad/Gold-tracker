import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

class GoldApp extends StatelessWidget {
  const GoldApp({super.key, this.locale, this.builder});
  final Locale? locale;
  final TransitionBuilder? builder;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: locale,
    builder: builder,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
    theme: ThemeData(
      colorSchemeSeed: const Color(0xff765400),
      scaffoldBackgroundColor: const Color(0xfff8f7f3),
    ),
    darkTheme: ThemeData(
      brightness: Brightness.dark,
      colorSchemeSeed: const Color(0xfff1ca73),
    ),
    home: Builder(
      builder: (context) {
        final t = AppLocalizations.of(context)!;
        return Scaffold(
          appBar: AppBar(title: Text(t.appTitle)),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Icon(Icons.account_balance_wallet_outlined, size: 56),
                const SizedBox(height: 24),
                Text(
                  t.welcome,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                Text(t.storage),
              ],
            ),
          ),
        );
      },
    ),
  );
}
