import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/database.dart';
import '../../ledger/application/ledger_controller.dart';
import '../../ledger/data/trade_record.dart';
import '../../ledger/data/trade_repository.dart';
import '../../prices/application/refresh_controller.dart';
import '../../settings/application/preferences.dart';
import '../../settings/application/profile_photo.dart';
import '../../settings/data/photo_store.dart';
import '../data/envelope.dart';
import '../data/restore.dart';

enum BackupFailure {
  invalid,
  authentication,
  version,
  tooLarge,
  passphrase,
  changed,
  storage,
  cancelled,
}

typedef EncryptedShare = Future<void> Function(File file);
typedef EncryptedPick = Future<Uint8List?> Function();

final backupTempDirectoryProvider = Provider<Future<Directory> Function()>(
  (ref) => getTemporaryDirectory,
);

final encryptedShareProvider = Provider<EncryptedShare>(
  (ref) => (file) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        fileNameOverrides: ['gold-backup.gld'],
      ),
    );
  },
);

final encryptedPickProvider = Provider<EncryptedPick>((ref) => _pickEncrypted);

Future<Uint8List?> _pickEncrypted() async {
  final result = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['gld'],
  );
  if (result.isEmpty) return null;
  final picked = result.single;
  final size = await picked.length();
  if (size == null) throw BackupFailure.invalid;
  if (size > maxBackupBytes) throw BackupFailure.tooLarge;
  final builder = BytesBuilder(copy: false);
  await for (final chunk in picked.readAsByteStream()) {
    if (chunk.length > maxBackupBytes - builder.length) {
      throw BackupFailure.tooLarge;
    }
    builder.add(chunk);
  }
  final bytes = builder.takeBytes();
  if (bytes.length != size) throw BackupFailure.invalid;
  return bytes;
}

final backupControllerProvider = Provider<BackupController>(
  (ref) => BackupController(ref),
);

final class BackupController {
  BackupController(this.ref);
  final Ref ref;
  RestorePreview? _pending;

  Future<void> export(String password, String confirmation) async {
    if (password != confirmation) throw BackupFailure.passphrase;
    _checkPassword(password);
    try {
      final database = ref.read(databaseProvider);
      final data = await _snapshot(database);
      final clear = Uint8List.fromList(utf8.encode(jsonEncode(data)));
      final sealed = await Isolate.run(() => Envelope.seal(clear, password));
      final directory = await ref.read(backupTempDirectoryProvider)();
      await _cleanEncryptedTemps(directory);
      final file = File(
        '${directory.path}/gold-${DateTime.now().microsecondsSinceEpoch}.gld',
      );
      try {
        await file.writeAsBytes(sealed, flush: true);
        await ref.read(encryptedShareProvider)(file);
      } finally {
        try {
          await file.delete();
        } on FileSystemException {
          /* encrypted temporary cleanup can retry on next export */
        }
      }
    } on BackupIssue catch (issue) {
      throw _mapIssue(issue);
    }
  }

  Future<ValidatedBackup> chooseAndValidate(String password) async {
    _pending = null;
    _checkPassword(password);
    final bytes = await ref.read(encryptedPickProvider)();
    if (bytes == null) throw BackupFailure.cancelled;
    try {
      final clear = await Isolate.run(
        () => Envelope.open(Uint8List.fromList(bytes), password),
      );
      final validated = decodeAndValidateBackup(clear);
      await validateBackupPhoto(validated);
      final revision = ref.read(ledgerProvider).asData?.value.revision;
      if (revision == null) throw BackupFailure.changed;
      _pending = RestorePreview(validated, revision);
      return validated;
    } on BackupIssue catch (issue) {
      throw _mapIssue(issue);
    }
  }

  Future<void> confirmRestore() async {
    final preview = _pending;
    if (preview == null) throw BackupFailure.changed;
    if (!preview.isCurrent(ref.read(ledgerProvider).asData?.value.revision)) {
      _pending = null;
      throw BackupFailure.changed;
    }
    try {
      ref.invalidate(quotesProvider);
      await ref
          .read(tradeRepositoryProvider)
          .replace(
            preview.ledgerRevision,
            () => replacePortableData(
              database: ref.read(databaseProvider),
              photos: ref.read(photoStoreProvider),
              backup: preview.backup,
            ),
          );
      _pending = null;
      ref.invalidate(ledgerProvider);
      ref.invalidate(tradeRepositoryProvider);
      ref.invalidate(preferencesProvider);
      ref.invalidate(quotesProvider);
    } on TradeConflict catch (conflict) {
      _pending = null;
      if (conflict == TradeConflict.revisionChanged) {
        throw BackupFailure.changed;
      }
      throw BackupFailure.storage;
    } catch (_) {
      throw BackupFailure.storage;
    }
  }

  void cancelRestore() {
    _pending = null;
  }

  Future<Map<String, Object?>> _snapshot(GoldDatabase database) async {
    final db = await database.open();
    return db.transaction((txn) async {
      final trades = await txn.query(
        'transactions',
        columns: tradeColumns,
        orderBy: 'occurred_at_utc,id',
      );
      final sets = await txn.query(
        'quote_sets',
        columns: const ['id', 'source', 'fetched_at_utc'],
        orderBy: 'id',
      );
      final prices = await txn.query(
        'gold_prices',
        columns: const [
          'set_id',
          'karat',
          'dealer',
          'quoted_at_utc',
          'dealer_buy_piastres_per_gram',
          'dealer_sell_piastres_per_gram',
          'stale',
        ],
        orderBy: 'set_id,karat',
      );
      if (trades.length > maxPortableRows ||
          sets.length > maxPortableRows ||
          prices.length > maxPortableRows) {
        throw BackupIssue.tooLarge;
      }
      final rows = await txn.query('settings', columns: const ['key', 'value']);
      final stored = {
        for (final row in rows) row['key'] as String: row['value'] as String,
      };
      final rawLocale = stored['language'];
      final name = stored['profile_name']?.trim();
      Uint8List? photo;
      final photoName = stored['profile_photo'] == null
          ? null
          : jsonDecode(stored['profile_photo']!);
      if (photoName != null) {
        if (photoName is! String || !isProfilePhotoName(photoName)) {
          throw BackupIssue.invalid;
        }
        final file = await ref.read(photoStoreProvider).fileFor(photoName);
        if (!await file.exists() ||
            await file.length() > maxProfilePhotoBytes) {
          throw BackupIssue.invalid;
        }
        final bytes = await file.readAsBytes();
        await validateProfilePhoto(bytes);
        photo = bytes;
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

  static Future<void> _cleanEncryptedTemps(Directory directory) async {
    try {
      await for (final entity in directory.list(followLinks: false)) {
        final name = entity.uri.pathSegments.last;
        if (entity is File && RegExp(r'^gold-[0-9]+\.gld$').hasMatch(name)) {
          try {
            await entity.delete();
          } on FileSystemException {
            // The current export still succeeds; the operating system can retry.
          }
        }
      }
    } on FileSystemException {
      // Cleanup does not affect portable data or export encryption.
    }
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
