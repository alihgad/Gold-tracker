import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/backup/data/envelope.dart';
import 'package:gold_tracker/features/backup/data/restore.dart';
import 'package:gold_tracker/features/settings/data/photo_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test('validates empty payload and rejects duplicate JSON keys', () {
    final empty = utf8.encode(
      '''{"schema":1,"transactions":[],"quote_sets":[],"gold_prices":[],"settings":{"locale":null,"theme":"system","hideAmounts":false,"onboardingStep":0,"onboardingComplete":false,"name":null},"photo":null}''',
    );
    expect(decodeAndValidateBackup(empty).tradeCount, 0);
    expect(
      () => decodeAndValidateBackup(
        utf8.encode(
          '''{"schema":1,"schema":1,"transactions":[],"quote_sets":[],"gold_prices":[],"settings":{"locale":null,"theme":"system","hideAmounts":false,"onboardingStep":0,"onboardingComplete":false,"name":null},"photo":null}''',
        ),
      ),
      throwsA(BackupIssue.invalid),
    );
  });

  test('restore preview is valid only for the captured ledger revision', () {
    final backup = decodeAndValidateBackup(utf8.encode(jsonEncode(payload())));
    final preview = RestorePreview(backup, 4);
    expect(preview.isCurrent(4), isTrue);
    expect(preview.isCurrent(5), isFalse);
    expect(preview.isCurrent(null), isFalse);
  });

  test(
    'validates large unordered quote-set references within supported limits',
    () {
      const count = 40000;
      final firstFetch = DateTime.now().millisecondsSinceEpoch - count;
      final sets = [
        for (var id = count; id > 0; id--)
          {'id': id, 'source': 'daleelak', 'fetched_at_utc': firstFetch + id},
      ];
      final prices = [
        for (var id = count; id > 0; id--)
          {
            'set_id': id,
            'karat': 24,
            'dealer': null,
            'quoted_at_utc': firstFetch + id,
            'dealer_buy_piastres_per_gram': 50000,
            'dealer_sell_piastres_per_gram': 51000,
            'stale': 0,
          },
      ];
      final encoded = utf8.encode(
        jsonEncode(payload(quoteSets: sets, goldPrices: prices)),
      );
      expect(decodeAndValidateBackup(encoded).quoteCount, count);
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  test('rejects oversells and inconsistent trade totals before preview', () {
    final raw = payload(
      transactions: [trade(1, 'sell', 1000), trade(2, 'buy', 1000)],
    );
    expect(
      () => decodeAndValidateBackup(utf8.encode(jsonEncode(raw))),
      throwsA(BackupIssue.invalid),
    );
    final bad = payload(
      transactions: [trade(1, 'buy', 1000)..['total_piastres'] = 9],
    );
    expect(
      () => decodeAndValidateBackup(utf8.encode(jsonEncode(bad))),
      throwsA(BackupIssue.invalid),
    );
  });

  test('replacement commits complete dataset and rolls back injected write failure', () async {
    final directory = await Directory.systemTemp.createTemp('gold_restore_');
    final appSupport = await Directory('${directory.path}/support').create();
    final database = GoldDatabase(
      factory: databaseFactoryFfi,
      path: '${directory.path}/gold.db',
    );
    final db = await database.open();
    final photos = PhotoStore(applicationSupport: () async => appSupport);
    final old = trade(7, 'buy', 1000);
    await db.insert('transactions', old);

    final firstPhoto = await png(2, 2);
    final valid = decodeAndValidateBackup(
      utf8.encode(
        jsonEncode(
          payload(transactions: [trade(2, 'buy', 2000)], photo: firstPhoto),
        ),
      ),
    );
    await replacePortableData(
      database: database,
      photos: photos,
      backup: valid,
    );
    expect((await db.query('transactions')).single['id'], 2);
    expect(
      (await db.query('settings')).map((r) => r['key']),
      containsAll([
        'theme',
        'hide_balances',
        'onboarding_step',
        'onboarding_complete',
      ]),
    );
    final photoName = jsonDecode(
      (await db.query(
            'settings',
            columns: ['value'],
            where: 'key = ?',
            whereArgs: ['profile_photo'],
          )).single['value']
          as String,
    ) as String;
    expect(await (await photos.fileFor(photoName)).readAsBytes(), firstPhoto);
    final orphanName = await photos.stageBytes(await png(1, 1));
    await photos.cleanUnreferenced(photoName);
    expect(await (await photos.fileFor(photoName)).exists(), isTrue);
    expect(await (await photos.fileFor(orphanName)).exists(), isFalse);

    final rollback = decodeAndValidateBackup(
      utf8.encode(
        jsonEncode(
          payload(
            transactions: [trade(3, 'buy', 3000)],
            photo: await png(3, 3),
          ),
        ),
      ),
    );
    await db.execute(
      "CREATE TRIGGER reject_restore BEFORE INSERT ON transactions WHEN NEW.id = 3 BEGIN SELECT RAISE(ABORT, 'injected failure'); END",
    );
    await expectLater(
      replacePortableData(database: database, photos: photos, backup: rollback),
      throwsA(anything),
    );
    expect((await db.query('transactions')).single['id'], 2);
    expect((await db.query('transactions')).single['weight_mg'], 2000);
    final afterFailure = jsonDecode(
      (await db.query(
            'settings',
            columns: ['value'],
            where: 'key = ?',
            whereArgs: ['profile_photo'],
          )).single['value']
          as String,
    ) as String;
    expect(afterFailure, photoName);
    expect(
      await (await photos.fileFor(afterFailure)).readAsBytes(),
      firstPhoto,
    );
    expect(
      Directory('${appSupport.path}/profile_photos')
          .listSync()
          .whereType<File>()
          .length,
      1,
    );
    await database.close();
    await directory.delete(recursive: true);
  });
}

Map<String, Object?> payload({
  List<Map<String, Object?>> transactions = const [],
  List<Map<String, Object?>> quoteSets = const [],
  List<Map<String, Object?>> goldPrices = const [],
  Uint8List? photo,
}) => {
  'schema': 1,
  'transactions': transactions,
  'quote_sets': quoteSets,
  'gold_prices': goldPrices,
  'settings': {
    'locale': 'en',
    'theme': 'dark',
    'hideAmounts': true,
    'onboardingStep': 0,
    'onboardingComplete': true,
    'name': null,
  },
  'photo': photo == null ? null : base64Encode(photo),
};

Future<Uint8List> png(int width, int height) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(const ui.Color(0xff765400), ui.BlendMode.src);
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  try {
    return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer
        .asUint8List();
  } finally {
    image.dispose();
    picture.dispose();
  }
}

Map<String, Object?> trade(int id, String kind, int weight) => {
  'id': id,
  'kind': kind,
  'karat': 24,
  'weight_mg': weight,
  'total_piastres': 10000,
  'input_mode': 'total',
  'input_price_piastres': 10000,
  'occurred_at_utc': 1700000000000 + id,
  'note': null,
  'created_at_utc': 1700000000000 + id,
  'updated_at_utc': 1700000000000 + id,
};
