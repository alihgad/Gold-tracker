import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/ledger/application/ledger_controller.dart';
import 'package:gold_tracker/features/settings/application/preferences.dart';
import 'package:gold_tracker/features/settings/application/profile_photo.dart';
import 'package:gold_tracker/features/settings/data/photo_store.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sqflite/sqflite.dart';

void profilePhotoCases(
  DatabaseFactory factory, {
  required Future<Directory> Function() temporaryDirectory,
  required void Function(String, Future<void> Function()) register,
}) {
  register(
    'private photo survives picker deletion and reopening, then is removed',
    () async {
      await _withSession(factory, temporaryDirectory, (session) async {
        final picked = await session.pickerFile('source.tmp');
        session.picker.selection = picked;
        await session.controller.pick(ImageSource.gallery);
        final name = session.current!;
        expect(isProfilePhotoName(name), isTrue);
        expect(name, isNot(contains(picked.path)));
        await File(picked.path).delete();
        await session.reopen();
        expect(session.current, name);
        expect(await (await session.store.fileFor(name)).exists(), isTrue);

        session.picker.selection = await session.pickerFile('second.tmp');
        await session.controller.pick(ImageSource.camera);
        final replacement = session.current!;
        expect(replacement, isNot(name));
        expect(await (await session.store.fileFor(name)).exists(), isFalse);
        expect(
          await (await session.store.fileFor(replacement)).exists(),
          isTrue,
        );
        expect(session.picker.sources, [
          ImageSource.gallery,
          ImageSource.camera,
        ]);

        await session.controller.remove();
        expect(session.current, isNull);
        expect(
          await (await session.store.fileFor(replacement)).exists(),
          isFalse,
        );
        await session.reopen();
        expect(session.current, isNull);
      });
    },
  );

  register(
    'cancellation and permission denial preserve the previous photo',
    () async {
      await _withSession(factory, temporaryDirectory, (session) async {
        await session.savePhoto();
        final previous = session.current!;
        session.picker.selection = null;
        await session.controller.pick(ImageSource.gallery);
        expect(session.issue, isNull);
        session.picker.errorCode = 'camera_access_denied';
        await session.controller.pick(ImageSource.camera);
        expect(session.issue, PhotoIssue.permission);
        expect(session.current, previous);
        expect(await (await session.store.fileFor(previous)).exists(), isTrue);
      });
    },
  );

  register(
    'rejects unsupported, malformed, oversized and excessive-pixel images',
    () async {
      await _withSession(factory, temporaryDirectory, (session) async {
        await session.savePhoto();
        final previous = session.current!;
        final huge = File('${session.directory.path}/oversize.tmp');
        final writer = await huge.open(mode: FileMode.write);
        await writer.truncate(maxProfilePhotoBytes + 1);
        await writer.close();
        final inputs = [
          await session.pickerFile(
            'fake.jpg',
            bytes: Uint8List.fromList([1, 2]),
          ),
          await session.pickerFile(
            'damaged.png',
            bytes: Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10, 0]),
          ),
          XFile(huge.path),
          await session.pickerFile('wide.png', bytes: await _png(4001, 3000)),
        ];
        for (final input in inputs) {
          session.picker.selection = input;
          await session.controller.pick(ImageSource.gallery);
          expect(session.issue, PhotoIssue.invalid);
          expect(session.current, previous);
        }
        expect(await (await session.store.fileFor(previous)).exists(), isTrue);
      });
    },
  );

  register(
    'failed replacement and removal keep the prior file and reference',
    () async {
      await _withSession(factory, temporaryDirectory, (session) async {
        await session.savePhoto();
        final previous = session.current!;
        final previousFile = await session.store.fileFor(previous);
        final db = await session.database.open();
        await db.execute("""
CREATE TRIGGER fail_photo_write BEFORE INSERT ON settings
WHEN NEW.key = 'profile_photo'
BEGIN SELECT RAISE(ABORT, 'test write failure'); END
""");
        session.picker.selection = await session.pickerFile('replacement.tmp');
        await session.controller.pick(ImageSource.gallery);
        expect(session.issue, PhotoIssue.saveFailed);
        expect(await previousFile.parent.list().toList(), hasLength(1));
        await session.controller.remove();
        expect(session.issue, PhotoIssue.saveFailed);
        await session.reopen();
        expect(session.current, previous);
        expect(await previousFile.exists(), isTrue);
        expect(await dbFileReference(session.database), '"$previous"');
      });
    },
  );

  register(
    'orphan cleanup preserves committed files and ignores unrelated paths',
    () async {
      await _withSession(factory, temporaryDirectory, (session) async {
        await session.savePhoto();
        final committed = await session.store.fileFor(session.current!);
        final orphan = await session.store.fileFor(
          await session.store.stage(await session.pickerFile('orphan-source')),
        );
        final pending = File('${orphan.parent.path}/${'a' * 32}.pending');
        await pending.writeAsString('interrupted write');
        final unrelated = File('${orphan.parent.path}/unrelated.txt');
        await unrelated.writeAsString('untouched');
        await session.store.cleanUnreferenced(session.current);
        expect(await committed.exists(), isTrue);
        expect(await orphan.exists(), isFalse);
        expect(await pending.exists(), isFalse);
        expect(await unrelated.exists(), isTrue);
        await expectLater(
          session.store.fileFor('../outside.png'),
          throwsA(isA<InvalidProfilePhoto>()),
        );
        final db = await session.database.open();
        await db.update(
          'settings',
          {'value': '"../outside.png"'},
          where: 'key = ?',
          whereArgs: ['profile_photo'],
        );
        await session.controller.recover();
        expect(session.issue, PhotoIssue.saveFailed);
        expect(await committed.exists(), isTrue);
      });
    },
  );
}

Future<void> profilePhotoProcessProbe(
  DatabaseFactory factory,
  Directory directory, {
  required bool seed,
}) async {
  if (seed) await directory.create();
  final session = _Session(directory, factory);
  await session.open();
  try {
    if (seed) {
      await session.savePhoto();
      await File('${directory.path}/seed.tmp').delete();
      final original = session.current!;
      session.picker.selection = null;
      await session.controller.pick(ImageSource.gallery);
      if (session.issue != null || session.current != original) {
        throw StateError('Cancellation did not preserve the photo');
      }
      session.picker.errorCode = 'camera_access_denied';
      await session.controller.pick(ImageSource.camera);
      if (session.issue != PhotoIssue.permission ||
          session.current != original) {
        throw StateError('Permission denial did not preserve the photo');
      }
    } else {
      final file = await session.store.fileFor(session.current!);
      if (!await file.exists() ||
          await File('${directory.path}/seed.tmp').exists()) {
        throw StateError('The private copy was lost after relaunch');
      }
      session.picker.selection = await session.pickerFile('replacement.tmp');
      await session.controller.pick(ImageSource.camera);
      final replacement = await session.store.fileFor(session.current!);
      if (replacement.path == file.path ||
          !await replacement.exists() ||
          await file.exists()) {
        throw StateError('The replacement was not committed and cleaned up');
      }
      await session.controller.remove();
      if (session.issue != null ||
          session.current != null ||
          await replacement.exists()) {
        throw StateError('Photo removal did not clear the reference and file');
      }
    }
  } finally {
    await session.close();
    if (!seed) await directory.delete(recursive: true);
  }
}

Future<String?> dbFileReference(GoldDatabase database) async {
  final rows = await (await database.open()).query(
    'settings',
    columns: ['value'],
    where: 'key = ?',
    whereArgs: ['profile_photo'],
  );
  return rows.single['value'] as String?;
}

Future<Uint8List> _png(int width, int height) async {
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

Future<void> _withSession(
  DatabaseFactory factory,
  Future<Directory> Function() temporaryDirectory,
  Future<void> Function(_Session) body,
) async {
  final directory = await temporaryDirectory();
  final session = _Session(directory, factory);
  try {
    await session.open();
    await body(session);
  } finally {
    await session.close();
    await directory.delete(recursive: true);
  }
}

class _Session {
  _Session(this.directory, this.factory)
    : store = PhotoStore(applicationSupport: () async => directory);

  final Directory directory;
  final DatabaseFactory factory;
  final PhotoStore store;
  final picker = _Picker();
  late GoldDatabase database;
  late ProviderContainer container;

  ProfilePhotoController get controller =>
      container.read(profilePhotoProvider.notifier);
  String? get current =>
      container.read(preferencesProvider).requireValue.photoFilename;
  PhotoIssue? get issue => container.read(profilePhotoProvider).issue;

  Future<void> open() async {
    database = GoldDatabase(
      factory: factory,
      path: '${directory.path}/profile.db',
    );
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database),
        photoStoreProvider.overrideWithValue(store),
        imagePickerProvider.overrideWithValue(picker),
      ],
    );
    await container.read(preferencesProvider.future);
  }

  Future<void> close() async {
    container.dispose();
    await database.close();
  }

  Future<void> reopen() async {
    await close();
    await open();
  }

  Future<XFile> pickerFile(String basename, {Uint8List? bytes}) async {
    final file = File('${directory.path}/$basename');
    await file.writeAsBytes(bytes ?? await _png(3, 2));
    return XFile(file.path);
  }

  Future<void> savePhoto() async {
    picker.selection = await pickerFile('seed.tmp');
    await controller.pick(ImageSource.gallery);
    if (issue != null || current == null) throw StateError('Cannot seed photo');
  }
}

final class _Picker extends ImagePicker {
  final sources = <ImageSource>[];
  XFile? selection;
  String? errorCode;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    sources.add(source);
    if (requestFullMetadata) throw StateError('Unexpected metadata request');
    if (errorCode case final code?) throw PlatformException(code: code);
    return selection;
  }
}
