import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/backup/application/backup_controller.dart';
import 'package:gold_tracker/features/backup/data/envelope.dart';
import 'package:gold_tracker/features/ledger/application/ledger_controller.dart';
import 'package:gold_tracker/features/ledger/domain/replay.dart';
import 'package:gold_tracker/features/security/application/lock_controller.dart';
import 'package:gold_tracker/features/settings/application/profile_photo.dart';
import 'package:gold_tracker/features/settings/data/photo_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  const password = 'synthetic test passphrase';

  test('encrypted export is shared and temporary file is deleted after chooser dismissal', () async {
    final home = await Directory.systemTemp.createTemp('gold_backup_share_');
    final db = GoldDatabase(
      factory: databaseFactoryFfi,
      path: '${home.path}/gold.db',
    );
    File? sharedFile;
    Uint8List? sharedBytes;
    final container = containerFor(
      home,
      db,
      share: (file) async {
        sharedFile = file;
        sharedBytes = await file.readAsBytes();
        // Returning without a target models the system chooser being dismissed.
      },
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
      await home.delete(recursive: true);
    });

    await container.read(backupControllerProvider).export(password, password);

    expect(sharedFile, isNotNull);
    expect(sharedBytes, isNotNull);
    expect(sharedBytes!.take(4), [0x47, 0x4c, 0x44, 0x54]);
    expect(
      utf8.decode(sharedBytes!, allowMalformed: true),
      isNot(contains('transactions')),
    );
    final clear = await Envelope.open(sharedBytes!, password);
    final payload = jsonDecode(utf8.decode(clear)) as Map<String, Object?>;
    expect(payload['transactions'], isEmpty);
    expect(await sharedFile!.exists(), isFalse);
    expect(Directory('${home.path}/tmp').listSync(), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('cancelled import selection and cancelled preview leave current rows intact', () async {
    final home = await Directory.systemTemp.createTemp('gold_backup_cancel_');
    final db = GoldDatabase(
      factory: databaseFactoryFfi,
      path: '${home.path}/gold.db',
    );
    final container = containerFor(home, db, pick: () async => null);
    addTearDown(() async {
      container.dispose();
      await db.close();
      await home.delete(recursive: true);
    });
    final database = await db.open();
    await database.insert('transactions', tradeRow(1, 5000));
    await container.read(ledgerProvider.future);
    final controller = container.read(backupControllerProvider);

    await expectLater(
      controller.chooseAndValidate(password),
      throwsA(BackupFailure.cancelled),
    );
    expect((await database.query('transactions')).single['id'], 1);
    controller.cancelRestore();
    expect((await database.query('transactions')).single['weight_mg'], 5000);
  });

  test('confirmation rejects a changed ledger revision and keeps the intervening write', () async {
    final home = await Directory.systemTemp.createTemp('gold_backup_revision_');
    final db = GoldDatabase(
      factory: databaseFactoryFfi,
      path: '${home.path}/gold.db',
    );
    final encrypted = await backupFor([tradeRow(9, 9000)], password);
    final container = containerFor(home, db, pick: () async => encrypted);
    addTearDown(() async {
      container.dispose();
      await db.close();
      await home.delete(recursive: true);
    });
    final database = await db.open();
    await database.insert('transactions', tradeRow(1, 1000));
    await container.read(ledgerProvider.future);
    final controller = container.read(backupControllerProvider);
    await controller.chooseAndValidate(password);
    await container
        .read(ledgerProvider.notifier)
        .apply(Mutation.add(draft(2000)), expectedRevision: 0);

    await expectLater(
      controller.confirmRestore(),
      throwsA(BackupFailure.changed),
    );
    expect(
      (await database.query('transactions', orderBy: 'id')).map((r) => r['id']),
      [1, 2],
    );
    expect(
      (await database.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [2],
      )).single['weight_mg'],
      2000,
    );
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('confirmed restore replaces rows, reloads providers and leaves secure lock storage alone', () async {
    final home = await Directory.systemTemp.createTemp('gold_backup_restore_');
    final db = GoldDatabase(
      factory: databaseFactoryFfi,
      path: '${home.path}/gold.db',
    );
    final encrypted = await backupFor([tradeRow(9, 9000)], password);
    final access = RecordingAccess();
    final container = containerFor(
      home,
      db,
      pick: () async => encrypted,
      access: access,
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
      await home.delete(recursive: true);
    });
    final database = await db.open();
    await database.insert('transactions', tradeRow(1, 1000));
    await container.read(ledgerProvider.future);
    final controller = container.read(backupControllerProvider);
    final preview = await controller.chooseAndValidate(password);
    expect(preview.tradeCount, 1);
    expect(preview.transactions.single['id'], 9);
    await controller.confirmRestore();

    final restored = await container.read(ledgerProvider.future);
    expect(restored.records.single.trade.id, 9);
    expect(restored.records.single.trade.mg, 9000);
    expect((await database.query('transactions')).single['id'], 9);
    expect(access.enabled, isTrue);
    expect(access.writes, 0);
  }, timeout: const Timeout(Duration(minutes: 2)));
}

ProviderContainer containerFor(
  Directory home,
  GoldDatabase database, {
  EncryptedShare? share,
  EncryptedPick? pick,
  DeviceAccess? access,
}) => ProviderContainer(
  overrides: [
    databaseProvider.overrideWithValue(database),
    clockProvider.overrideWithValue(
      () => DateTime.now().millisecondsSinceEpoch,
    ),
    photoStoreProvider.overrideWithValue(
      PhotoStore(
        applicationSupport: () async => Directory('${home.path}/support'),
      ),
    ),
    backupTempDirectoryProvider.overrideWithValue(
      () async => Directory('${home.path}/tmp')..createSync(recursive: true),
    ),
    if (share != null) encryptedShareProvider.overrideWithValue(share),
    if (pick != null) encryptedPickProvider.overrideWithValue(pick),
    if (access != null) accessProvider.overrideWithValue(access),
  ],
);

class RecordingAccess implements DeviceAccess {
  bool enabled = true;
  int writes = 0;

  @override
  Future<bool> read() async => enabled;

  @override
  Future<void> write(bool enabled) async {
    writes++;
    this.enabled = enabled;
  }

  @override
  Future<bool> authenticate(String reason) async => true;
}

Map<String, Object?> tradeRow(int id, int mg) => {
  'id': id,
  'kind': 'buy',
  'karat': 24,
  'weight_mg': mg,
  'total_piastres': 10000,
  'input_mode': 'total',
  'input_price_piastres': 10000,
  'occurred_at_utc': 1700000000000 + id,
  'note': null,
  'created_at_utc': 1700000000000 + id,
  'updated_at_utc': 1700000000000 + id,
};

TradeDraft draft(int mg) => (
  timeMs: 1700000001000,
  kind: Kind.buy,
  karat: 24,
  mg: mg,
  input: 12000,
  mode: InputMode.total,
);

Future<Uint8List> backupFor(
  List<Map<String, Object?>> trades,
  String password,
) async {
  final payload = {
    'schema': 1,
    'transactions': trades,
    'quote_sets': <Map<String, Object?>>[],
    'gold_prices': <Map<String, Object?>>[],
    'settings': {
      'locale': null,
      'theme': 'system',
      'hideAmounts': false,
      'onboardingStep': 0,
      'onboardingComplete': false,
      'name': null,
    },
    'photo': null,
  };
  return Envelope.seal(
    Uint8List.fromList(utf8.encode(jsonEncode(payload))),
    password,
  );
}
