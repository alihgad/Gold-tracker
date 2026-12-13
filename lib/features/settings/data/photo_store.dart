import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

const maxProfilePhotoBytes = 5 * 1024 * 1024;
const maxProfilePhotoPixels = 12000000;
final _photoName = RegExp(r'^[a-f0-9]{32}\.(png|jpg)$');
final _stageName = RegExp(r'^[a-f0-9]{32}\.pending$');

bool isProfilePhotoName(String name) =>
    name.length == 36 && _photoName.hasMatch(name);

final class InvalidProfilePhoto implements Exception {
  const InvalidProfilePhoto();
}

final class PhotoStore {
  PhotoStore({Future<Directory> Function()? applicationSupport})
    : _applicationSupport =
          applicationSupport ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _applicationSupport;
  final _random = Random.secure();

  Future<Directory> _directory() async =>
      Directory('${(await _applicationSupport()).path}/profile_photos');

  Future<File> fileFor(String name) async {
    if (!isProfilePhotoName(name)) throw const InvalidProfilePhoto();
    return File('${(await _directory()).path}/$name');
  }

  Future<String> stage(XFile source) async {
    if (await source.length() > maxProfilePhotoBytes) {
      throw const InvalidProfilePhoto();
    }
    final chunks = BytesBuilder(copy: false);
    await for (final chunk in source.openRead()) {
      if (chunk.length > maxProfilePhotoBytes - chunks.length) {
        throw const InvalidProfilePhoto();
      }
      chunks.add(chunk);
    }
    final bytes = chunks.takeBytes();
    return stageBytes(bytes);
  }

  Future<String> stageBytes(Uint8List bytes) async {
    if (bytes.isEmpty || bytes.length > maxProfilePhotoBytes) {
      throw const InvalidProfilePhoto();
    }
    final extension = _format(bytes);
    await validateProfilePhoto(bytes);

    final directory = await (await _directory()).create(recursive: true);
    final id = List.generate(
      16,
      (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final name = '$id.$extension';
    final pending = File('${directory.path}/$id.pending');
    await pending.create(exclusive: true);
    try {
      await pending.writeAsBytes(bytes, flush: true);
      final stagedBytes = await pending.readAsBytes();
      if (stagedBytes.length != bytes.length ||
          !Iterable<int>.generate(bytes.length)
              .every((index) => stagedBytes[index] == bytes[index])) {
        throw const InvalidProfilePhoto();
      }
      await validateProfilePhoto(stagedBytes);
      await pending.rename('${directory.path}/$name');
    } finally {
      await _discard(pending);
    }
    return name;
  }

  Future<void> discard(String name) async => _discard(await fileFor(name));

  Future<void> cleanUnreferenced(String? active) async {
    final directory = await _directory();
    if (!await directory.exists()) return;
    await for (final entry in directory.list(followLinks: false)) {
      final name = entry.uri.pathSegments.last;
      if (entry is File &&
          name != active &&
          (isProfilePhotoName(name) || _stageName.hasMatch(name))) {
        await _discard(entry);
      }
    }
  }

  Future<void> _discard(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      // A later startup can retry cleanup. Never invalidate the saved reference.
    }
  }
}

String _format(Uint8List bytes) {
  const png = [137, 80, 78, 71, 13, 10, 26, 10];
  if (bytes.length >= png.length &&
      Iterable<int>.generate(png.length).every((i) => bytes[i] == png[i])) {
    return 'png';
  }
  if (bytes.length >= 3 &&
      bytes[0] == 255 &&
      bytes[1] == 216 &&
      bytes[2] == 255) {
    return 'jpg';
  }
  throw const InvalidProfilePhoto();
}

Future<void> validateProfilePhoto(Uint8List bytes) async {
  if (bytes.isEmpty || bytes.length > maxProfilePhotoBytes) {
    throw const InvalidProfilePhoto();
  }
  _format(bytes);
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    if (descriptor.width <= 0 ||
        descriptor.height <= 0 ||
        descriptor.width > maxProfilePhotoPixels ~/ descriptor.height) {
      throw const InvalidProfilePhoto();
    }
    codec = await descriptor.instantiateCodec();
    if (codec.frameCount != 1) throw const InvalidProfilePhoto();
    final frame = await codec.getNextFrame();
    frame.image.dispose();
  } on Exception {
    throw const InvalidProfilePhoto();
  } finally {
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}
