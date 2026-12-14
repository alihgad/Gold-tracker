import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gold_tracker/app/router.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/ledger/application/ledger_controller.dart';
import 'package:gold_tracker/features/ledger/data/trade_record.dart';
import 'package:gold_tracker/features/ledger/domain/replay.dart';
import 'package:gold_tracker/features/prices/application/refresh_controller.dart';
import 'package:gold_tracker/features/prices/data/quote_repository.dart';
import 'package:gold_tracker/features/settings/application/preferences.dart';
import 'package:gold_tracker/features/settings/data/settings_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

ProviderContainer createAppContainer({
  bool onboardingComplete = false,
  String? initialRoute,
  MemorySettingsRepository? repository,
}) {
  final settings =
      repository ??
      MemorySettingsRepository(
        PreferencesSnapshot(
          locale: const Locale('en'),
          themeMode: ThemeMode.system,
          onboardingStep: 0,
          onboardingComplete: onboardingComplete,
        ),
      );
  return ProviderContainer(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(settings),
      preferencesProvider.overrideWithBuild(
        (ref, _) => ref.watch(settingsRepositoryProvider).load(),
      ),
      ledgerProvider.overrideWithBuild(
        (ref, _) async => (
          revision: 0,
          records: <TradeRecord>[],
          positions: <int, Position>{},
        ),
      ),
      quoteRepositoryProvider.overrideWithValue(
        QuoteRepository(
          GoldDatabase(factory: databaseFactoryFfi),
          allowed: const {},
        ),
      ),
      if (initialRoute != null)
        initialRouteProvider.overrideWithValue(initialRoute),
    ],
  );
}

final class MemorySettingsRepository extends SettingsRepository {
  MemorySettingsRepository(this.value)
    : super(GoldDatabase(factory: databaseFactoryFfi, path: ':memory:'));

  PreferencesSnapshot value;

  @override
  Future<PreferencesSnapshot> load() async => value;

  @override
  Future<void> setLanguage(Locale locale) async {
    value = value.copyWith(locale: locale);
  }

  @override
  Future<void> setTheme(ThemeMode mode) async {
    value = value.copyWith(themeMode: mode);
  }

  @override
  Future<void> setHideBalances(bool hidden) async {
    value = value.copyWith(hideBalances: hidden);
  }

  @override
  Future<void> setOnboardingStep(int step) async {
    value = value.copyWith(onboardingStep: step);
  }

  @override
  Future<void> setProfileName(String? name) async {
    final normalized = name?.trim();
    value = normalized == null || normalized.isEmpty
        ? value.copyWith(clearProfileName: true)
        : value.copyWith(profileName: normalized);
  }

  @override
  Future<void> completeOnboarding() async {
    value = value.copyWith(onboardingComplete: true, onboardingStep: 0);
  }
}
