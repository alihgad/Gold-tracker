import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';

import 'migrations.dart';

enum StorageFailure {
  openFailed,
  migrationFailed,
  readFailed,
  writeFailed,
  diskFull,
}

final class GoldDatabase {
  GoldDatabase({required this._factory, this._path});

  final DatabaseFactory _factory;
  final String? _path;
  Future<Database>? _connection;
  Future<void>? _closing;

  Future<Database> open() async {
    final closing = _closing;
    if (closing != null) await closing;
    return _connection ??= Future<Database>(_open);
  }

  Future<String> _defaultPath() async {
    final original = '${await _factory.getDatabasesPath()}/Gold tracker.db';
    if (Platform.isAndroid) {
      final persistent = await _persistentAndroidPath(original);
      if (persistent != null) return persistent;
    }
    // Never orphan a database from an earlier installation.
    if (!Platform.isIOS || await _factory.databaseExists(original)) {
      return original;
    }
    return '${(await getApplicationSupportDirectory()).path}/Gold tracker.db';
  }

  /// Android: keep the ledger in `Download/GoldTracker/` on shared
  /// storage so it survives uninstall/reinstall (the private databases
  /// folder is wiped with the app). Requires the all-files-access
  /// permission; when it is not granted we silently keep the private
  /// location. The first successful grant copies the existing private
  /// database (plus sidecar files) over, so no trades are lost. Note
  /// Android revokes all-files access on uninstall, so after a reinstall
  /// the system asks for it once more — the data file is already there.
  Future<String?> _persistentAndroidPath(String original) async {
    try {
      var status = await Permission.manageExternalStorage.status;
      if (!status.isGranted) {
        status = await Permission.manageExternalStorage.request();
      }
      if (!status.isGranted) return null;
      final filesDir = await getExternalStorageDirectory();
      if (filesDir == null) return null;
      final cut = filesDir.path.indexOf('/Android/data/');
      if (cut < 0) return null;
      final root = filesDir.path.substring(0, cut);
      final dir = Directory('$root/Download/GoldTracker');
      await dir.create(recursive: true);
      final external = '${dir.path}/Gold tracker.db';
      if (!await File(external).exists() && await File(original).exists()) {
        // No connection is open yet, so copying the files is safe.
        await File(original).copy(external);
        for (final suffix in ['-wal', '-shm', '-journal']) {
          final sidecar = File('$original$suffix');
          if (await sidecar.exists()) {
            await sidecar.copy('$external$suffix');
          }
        }
      }
      return external;
    } catch (_) {
      return null;
    }
  }

  Future<Database> _open() async {
    try {
      final path = _path ?? await _defaultPath();
      return await _factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: schemaVersion,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, version) async {
            try {
              await createSchema(db, version);
            } catch (_) {
              throw StorageFailure.migrationFailed;
            }
          },
          onUpgrade: rejectVersionChange,
          onDowngrade: rejectVersionChange,
        ),
      );
    } on UnsupportedSchemaVersion {
      _connection = null;
      throw StorageFailure.migrationFailed;
    } on StorageFailure {
      _connection = null;
      rethrow;
    } catch (_) {
      _connection = null;
      throw StorageFailure.openFailed;
    }
  }

  Future<void> close() => _closing ??= Future<void>(_close);

  Future<void> _close() async {
    final pending = _connection;
    try {
      if (pending != null) {
        final db = await pending;
        await db.close();
      }
    } on StorageFailure {
      // A failed open left no connection to close.
    } finally {
      _connection = null;
      _closing = null;
    }
  }
}
