import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/database.dart';
import 'photo_store.dart';

const _languageKey = 'language';
const _themeKey = 'theme';
const _onboardingStepKey = 'onboarding_step';
const _onboardingCompleteKey = 'onboarding_complete';
const _profileNameKey = 'profile_name';
const _photoKey = 'profile_photo';
const _hideBalancesKey = 'hide_balances';

final class PreferencesSnapshot {
  const PreferencesSnapshot({
    required this.locale,
    required this.themeMode,
    required this.onboardingStep,
    required this.onboardingComplete,
    this.hideBalances = false,
    this.profileName,
    this.photoFilename,
  });

  final Locale locale;
  final ThemeMode themeMode;
  final int onboardingStep;
  final bool onboardingComplete;
  final bool hideBalances;
  final String? profileName;
  final String? photoFilename;

  PreferencesSnapshot copyWith({
    Locale? locale,
    ThemeMode? themeMode,
    int? onboardingStep,
    bool? onboardingComplete,
    bool? hideBalances,
    String? profileName,
    bool clearProfileName = false,
    String? photoFilename,
    bool clearPhoto = false,
  }) => PreferencesSnapshot(
    locale: locale ?? this.locale,
    themeMode: themeMode ?? this.themeMode,
    onboardingStep: onboardingStep ?? this.onboardingStep,
    onboardingComplete: onboardingComplete ?? this.onboardingComplete,
    hideBalances: hideBalances ?? this.hideBalances,
    profileName: clearProfileName ? null : profileName ?? this.profileName,
    photoFilename: clearPhoto ? null : photoFilename ?? this.photoFilename,
  );
}

class SettingsRepository {
  SettingsRepository(this._database, {Locale? deviceLocale})
    : _fallbackLocale = _supportedLocale(
        deviceLocale ?? PlatformDispatcher.instance.locale,
      );

  final GoldDatabase _database;
  final Locale _fallbackLocale;
  Future<void> _tail = Future<void>.value();

  Future<PreferencesSnapshot> load() async {
    await _tail;
    final db = await _database.open();
    final rows = await db.query('settings', columns: ['key', 'value']);
    final values = {for (final row in rows) row['key']: row['value'] as String};
    final locale = values[_languageKey];
    final theme = values[_themeKey];
    final step = int.tryParse(values[_onboardingStepKey] ?? '') ?? 0;
    final complete = values[_onboardingCompleteKey] == 'true';
    final name = values[_profileNameKey]?.trim();
    return PreferencesSnapshot(
      locale: locale == null
          ? _fallbackLocale
          : _supportedLocale(Locale(locale)),
      themeMode:
          ThemeMode.values.where((value) => value.name == theme).firstOrNull ??
          ThemeMode.system,
      onboardingStep: step.clamp(0, 1),
      onboardingComplete: complete,
      hideBalances: values[_hideBalancesKey] == 'true',
      profileName: name == null || name.isEmpty ? null : name,
      photoFilename: _decodePhoto(values[_photoKey]),
    );
  }

  Future<void> setLanguage(Locale locale) =>
      _write({_languageKey: _supportedLocale(locale).languageCode});

  Future<void> setTheme(ThemeMode mode) => _write({_themeKey: mode.name});

  Future<void> setHideBalances(bool hidden) =>
      _write({_hideBalancesKey: '$hidden'});

  Future<void> setOnboardingStep(int step) {
    RangeError.checkValueInInterval(step, 0, 1, 'step');
    return _write({_onboardingStepKey: '$step'});
  }

  Future<void> setProfileName(String? name) =>
      _write({_profileNameKey: name?.trim() ?? ''});

  Future<void> completeOnboarding() =>
      _write({_onboardingStepKey: '0', _onboardingCompleteKey: 'true'});

  Future<String?> replacePhotoFilename(String? filename) {
    if (filename != null && !isProfilePhotoName(filename)) {
      throw const InvalidProfilePhoto();
    }
    return _transaction((txn) async {
      final rows = await txn.query(
        'settings',
        columns: ['value'],
        where: 'key = ?',
        whereArgs: [_photoKey],
      );
      final previous = _decodePhoto(rows.firstOrNull?['value'] as String?);
      await _put(txn, _photoKey, jsonEncode(filename));
      return previous;
    });
  }

  Future<void> _write(Map<String, String> values) => _transaction((txn) async {
    for (final entry in values.entries) {
      await _put(txn, entry.key, entry.value);
    }
  });

  Future<T> _transaction<T>(Future<T> Function(Transaction) update) {
    final result = _tail.then((_) async {
      final db = await _database.open();
      return db.transaction(update);
    });
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }
}

Future<void> _put(Transaction txn, String key, String value) async {
  await txn.insert('settings', {
    'key': key,
    'value': value,
  }, conflictAlgorithm: ConflictAlgorithm.replace);
}

String? _decodePhoto(String? value) {
  if (value == null) return null;
  final decoded = jsonDecode(value);
  if (decoded == null) return null;
  if (decoded is String && isProfilePhotoName(decoded)) return decoded;
  throw const FormatException('Invalid profile photo reference');
}

Locale _supportedLocale(Locale locale) =>
    locale.languageCode == 'ar' ? const Locale('ar') : const Locale('en');
