import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/ledger/application/ledger_controller.dart';
import 'package:gold_tracker/features/settings/application/preferences.dart';
import 'package:gold_tracker/features/settings/data/settings_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test(
    'preferences controller restores onboarding after process recreation',
    () async {
      final directory = await Directory.systemTemp.createTemp('gold_prefs_');
      final path = '${directory.path}/settings.db';
      var database = GoldDatabase(factory: databaseFactoryFfi, path: path);
      var container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(database)],
      );
      await container.read(preferencesProvider.future);
      await container.read(preferencesProvider.notifier).setOnboardingStep(1);
      await container.read(preferencesProvider.notifier).setProfileName('Mona');
      container.dispose();
      await database.close();

      database = GoldDatabase(factory: databaseFactoryFfi, path: path);
      container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(database)],
      );
      final restored = await container.read(preferencesProvider.future);
      expect(restored.onboardingStep, 1);
      expect(restored.profileName, 'Mona');
      expect(restored.onboardingComplete, isFalse);
      container.dispose();
      await database.close();
      await directory.delete(recursive: true);
    },
  );

  test('onboarding step and optional name survive restart and skip', () async {
    final directory = await Directory.systemTemp.createTemp('gold_setup_');
    final path = '${directory.path}/settings.db';
    var database = GoldDatabase(factory: databaseFactoryFfi, path: path);
    var repository = SettingsRepository(database);
    await repository.setOnboardingStep(1);
    await repository.setProfileName('Mona');
    await database.close();

    database = GoldDatabase(factory: databaseFactoryFfi, path: path);
    repository = SettingsRepository(database);
    final resumed = await repository.load();
    expect(resumed.onboardingStep, 1);
    expect(resumed.onboardingComplete, isFalse);
    expect(resumed.profileName, 'Mona');
    await repository.completeOnboarding();
    await database.close();

    database = GoldDatabase(factory: databaseFactoryFfi, path: path);
    repository = SettingsRepository(database);
    final skipped = await repository.load();
    expect(skipped.onboardingComplete, isTrue);
    expect(skipped.onboardingStep, 0);
    expect(skipped.profileName, 'Mona');
    await database.close();
    await directory.delete(recursive: true);
  });

  test(
    'language and theme persist independently across database reopen',
    () async {
      final directory = await Directory.systemTemp.createTemp('gold_settings_');
      final path = '${directory.path}/settings.db';
      var database = GoldDatabase(factory: databaseFactoryFfi, path: path);
      var repository = SettingsRepository(
        database,
        deviceLocale: const Locale('ar'),
      );

      final defaults = await repository.load();
      expect(defaults.locale, const Locale('ar'));
      expect(defaults.themeMode, ThemeMode.system);
      await repository.setLanguage(const Locale('en'));
      await repository.setTheme(ThemeMode.dark);
      await repository.setHideBalances(true);
      await database.close();

      database = GoldDatabase(factory: databaseFactoryFfi, path: path);
      repository = SettingsRepository(
        database,
        deviceLocale: const Locale('ar'),
      );
      final restored = await repository.load();
      expect(restored.locale, const Locale('en'));
      expect(restored.themeMode, ThemeMode.dark);
      expect(restored.hideBalances, isTrue);

      await database.close();
      await directory.delete(recursive: true);
    },
  );
}
