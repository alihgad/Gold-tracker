import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ledger/application/ledger_controller.dart';
import '../data/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

final preferencesProvider =
    AsyncNotifierProvider<PreferencesController, PreferencesSnapshot>(
      PreferencesController.new,
      retry: (_, _) => null,
    );

final class PreferencesController extends AsyncNotifier<PreferencesSnapshot> {
  @override
  Future<PreferencesSnapshot> build() =>
      ref.watch(settingsRepositoryProvider).load();

  Future<void> setLanguage(Locale locale) async {
    await ref.read(settingsRepositoryProvider).setLanguage(locale);
    _update((current) => current.copyWith(locale: locale));
  }

  Future<void> setTheme(ThemeMode mode) async {
    await ref.read(settingsRepositoryProvider).setTheme(mode);
    _update((current) => current.copyWith(themeMode: mode));
  }

  Future<void> setHideBalances(bool hidden) async {
    await ref.read(settingsRepositoryProvider).setHideBalances(hidden);
    _update((current) => current.copyWith(hideBalances: hidden));
  }

  Future<void> setOnboardingStep(int step) async {
    await ref.read(settingsRepositoryProvider).setOnboardingStep(step);
    _update((current) => current.copyWith(onboardingStep: step));
  }

  Future<void> setProfileName(String? name) async {
    await ref.read(settingsRepositoryProvider).setProfileName(name);
    final normalized = name?.trim();
    _update(
      (current) => normalized == null || normalized.isEmpty
          ? current.copyWith(clearProfileName: true)
          : current.copyWith(profileName: normalized),
    );
  }

  Future<void> completeOnboarding() async {
    await ref.read(settingsRepositoryProvider).completeOnboarding();
    _update((current) => current.copyWith(onboardingComplete: true));
  }

  Future<String?> replacePhotoFilename(String? filename) async {
    final previous = await ref
        .read(settingsRepositoryProvider)
        .replacePhotoFilename(filename);
    if (ref.mounted) {
      _update(
        (current) => current.copyWith(
          photoFilename: filename,
          clearPhoto: filename == null,
        ),
      );
    }
    return previous;
  }

  void _update(PreferencesSnapshot Function(PreferencesSnapshot) change) {
    final current = state.asData?.value;
    if (current != null && ref.mounted) state = AsyncData(change(current));
  }
}
