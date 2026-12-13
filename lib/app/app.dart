import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/settings/application/preferences.dart';
import '../features/settings/application/profile_photo.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import 'theme.dart';

class GoldApp extends ConsumerWidget {
  const GoldApp({super.key, this.locale, this.builder});
  final Locale? locale;
  final TransitionBuilder? builder;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesProvider).asData?.value;
    ref.watch(profilePhotoStartupProvider);
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      locale: locale ?? preferences?.locale,
      themeMode: preferences?.themeMode ?? ThemeMode.system,
      builder: builder,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      theme: buildGoldTheme(),
      darkTheme: buildGoldTheme(dark: true),
      routerConfig: router,
    );
  }
}
