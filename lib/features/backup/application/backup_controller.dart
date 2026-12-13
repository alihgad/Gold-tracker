import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/database.dart';
import '../../ledger/application/ledger_controller.dart';
import '../../settings/application/preferences.dart';
import '../../settings/data/photo_store.dart';
import '../data/envelope.dart';
import '../data/restore.dart';

enum BackupFailure { invalid, authentication, version, tooLarge, passphrase, changed, storage, cancelled }

final backupControllerProvider = Provider<BackupController>((ref) => BackupController(ref));

final class BackupController {
  BackupController(this.ref);
  final Ref ref;
  ValidatedBackup? _pending;
  int? _pendingRevision;

  Future<void> export(String password, String confirmation) async {
    if (password != confirmation) throw BackupFailure.passphrase;
    _checkPassword(password);
    try {
      final database = ref.read(databaseProvider);
      final data = await _snapshot(database);
      final clear = Uint8List.fromList(utf8.encode(jsonEncode(data)));
      final sealed = await Isolate.run(() => Envelope.seal(clear, password));
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/gold-${DateTime.now().microsecondsSinceEpoch}.gld');
      try {
        await file.writeAsBytes(sealed, flush: true);
        await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], fileNameOverrides: ['gold-backup.gld']));
      } finally {
        try { await file.delete(); } on FileSystemException { /* encrypted temporary cleanup can retry on next export */ }
      }
    } on BackupIssue catch (issue) { throw _mapIssue(issue); }
  }

  Future<ValidatedBackup> chooseAndValidate(String password) async {
    _pending = null;
    _pendingRevision = null;
    _checkPassword(password);
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: const ['gld'], withData: true, allowMultiple: false);
    if (result == null || result.files.isEmpty) throw BackupFailure.cancelled;
    final picked = result.files.single;
    if (picked.size > maxBackupBytes) throw BackupFailure.tooLarge;
    final bytes = picked.bytes;
    if (bytes == null || bytes.length != picked.size) throw BackupFailure.invalid;
    try {
      final clear = await Isolate.run(() => Envelope.open(Uint8List.fromList(bytes), password));
      final validated = decodeAndValidateBackup(clear);
      await validateBackupPhoto(validated);
      _pending = validated;
      _pendingRevision = ref.read(ledgerProvider).asData?.value.revision;
      return validated;
    } on BackupIssue catch (issue) { throw _mapIssue(issue); }
  }

  Future<void> confirmRestore() async {
    final pending = _pending;
    if (pending == null) throw BackupFailure.changed;
    if (ref.read(ledgerProvider).asData?.value.revision != _pendingRevision) {
      _pending = null;
      throw BackupFailure.changed;
    }
    try {
      await replacePortableData(database: ref.read(databaseProvider), photos: ref.read(photoStoreProvider), backup: pending);
      _pending = null;
      _pendingRevision = null;
      ref.invalidate(ledgerProvider);
      ref.invalidate(preferencesProvider);
      ref.invalidate(quotesProvider);
    } catch (_) {
      throw BackupFailure.storage;
    }
  }

  void cancelRestore() { _pending = null; _pendingRevision = null; }

  Future<Map<String, Object?>> _snapshot(GoldDatabase database) async {
    final db = await database.open();
    return db.transaction((txn) async {
      final trades = await txn.query('transactions', columns: tradeColumns, orderBy: 'occurred_at_utc,id');
      final sets = await txn.query('quote_sets', columns: const ['id', 'source', 'fetched_at_utc'], orderBy: 'id');
      final prices = await txn.query('gold_prices', columns: const ['set_id', 'karat', 'dealer', 'quoted_at_utc', 'dealer_buy_piastres_per_gram', 'dealer_sell_piastres_per_gram', 'stale'], orderBy: 'set_id,karat');
      if (trades.length > maxPortableRows || sets.length > maxPortableRows || prices.length > maxPortableRows) throw BackupIssue.tooLarge;
      final rows = await txn.query('settings', columns: const ['key', 'value']);
      final stored = {for (final row in rows) row['key'] as String: row['value'] as String};
      final rawLocale = stored['language'];
      final name = stored['profile_name']?.trim();
      Uint8List? photo;
      final photoName = stored['profile_photo'] == null ? null : jsonDecode(stored['profile_photo']!);
      if (photoName != null) {
        if (photoName is! String || !isProfilePhotoName(photoName)) throw BackupIssue.invalid;
        final file = await ref.read(photoStoreProvider).fileFor(photoName);
        if (!await file.exists() || await file.length() > maxProfilePhotoBytes) throw BackupIssue.invalid;
        photo = await file.readAsBytes();
        await validateProfilePhoto(photo);
      }
      return {
        'schema': 1,
        'transactions': trades,
        'quote_sets': sets,
        'gold_prices': prices,
        'settings': {
          'locale': rawLocale == null || rawLocale.isEmpty ? null : rawLocale,
          'theme': stored['theme'] ?? 'system',
          'hideAmounts': stored['hide_balances'] == 'true',
          'onboardingStep': int.tryParse(stored['onboarding_step'] ?? '') ?? 0,
          'onboardingComplete': stored['onboarding_complete'] == 'true',
          'name': name == null || name.isEmpty ? null : name,
        },
        'photo': photo == null ? null : base64Encode(photo),
      };
    });
  }

  static void _checkPassword(String password) {
    final length = utf8.encode(password).length;
    if (length == 0 || length > 1024) throw BackupFailure.passphrase;
  }

  static BackupFailure _mapIssue(BackupIssue issue) => switch (issue) {
    BackupIssue.invalid => BackupFailure.invalid,
    BackupIssue.authentication => BackupFailure.authentication,
    BackupIssue.version => BackupFailure.version,
    BackupIssue.tooLarge => BackupFailure.tooLarge,
    BackupIssue.passphrase => BackupFailure.passphrase,
    BackupIssue.changed => BackupFailure.changed,
  };
}

