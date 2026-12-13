import 'dart:io';

import 'package:path_provider/path_provider.dart';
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
    // Never orphan a database from an earlier installation.
    if (!Platform.isIOS || await _factory.databaseExists(original)) {
      return original;
    }
    return '${(await getApplicationSupportDirectory()).path}/Gold tracker.db';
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
