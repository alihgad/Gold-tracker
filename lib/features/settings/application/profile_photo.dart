import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../data/photo_store.dart';
import 'preferences.dart';

enum PhotoIssue { permission, cameraUnavailable, invalid, saveFailed }

final imagePickerProvider = Provider<ImagePicker>((ref) => ImagePicker());
final photoStoreProvider = Provider<PhotoStore>((ref) => PhotoStore());
final profilePhotoFileProvider = FutureProvider.autoDispose
    .family<File, String>(
      (ref, name) => ref.watch(photoStoreProvider).fileFor(name),
    );

final profilePhotoProvider =
    NotifierProvider<ProfilePhotoController, ({bool busy, PhotoIssue? issue})>(
      ProfilePhotoController.new,
    );

final profilePhotoStartupProvider = Provider<void>((ref) {
  if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return;
  ref.listen(preferencesProvider, (_, next) {
    if (next.asData == null) return;
    unawaited(
      Future.microtask(() async {
        if (ref.mounted) {
          await ref.read(profilePhotoProvider.notifier).recover();
        }
      }),
    );
  }, fireImmediately: true);
});

final class ProfilePhotoController
    extends Notifier<({bool busy, PhotoIssue? issue})> {
  bool _recovered = false;

  @override
  ({bool busy, PhotoIssue? issue}) build() => (busy: false, issue: null);

  Future<void> pick(ImageSource source) => _run(() async {
    final photo = await ref
        .read(imagePickerProvider)
        .pickImage(
          source: source,
          maxWidth: 3000,
          maxHeight: 3000,
          imageQuality: 90,
          requestFullMetadata: false,
        );
    if (ref.mounted && photo != null) await _replace(photo);
  });

  Future<void> remove() => _run(() => _replace(null));

  Future<void> recover() => _run(() async {
    if (_recovered) return;
    _recovered = true;
    final settings = ref.read(settingsRepositoryProvider);
    final store = ref.read(photoStoreProvider);
    final committed = await settings.load();
    try {
      await store.cleanUnreferenced(committed.photoFilename);
    } on FileSystemException {
      // Cleanup is retried after the next launch.
    }
    if (!Platform.isAndroid || !ref.mounted) return;
    final response = await ref.read(imagePickerProvider).retrieveLostData();
    if (response.exception case final error?) throw error;
    final photo = response.files?.firstOrNull;
    if (ref.mounted && photo != null) await _replace(photo);
  }, onlyOnce: true);

  Future<void> _replace(XFile? photo) async {
    final store = ref.read(photoStoreProvider);
    final settings = ref.read(settingsRepositoryProvider);
    final preferences = ref.read(preferencesProvider.notifier);
    final staged = photo == null ? null : await store.stage(photo);
    final String? previous;
    try {
      previous = await preferences.replacePhotoFilename(staged);
    } catch (_) {
      if (staged != null) {
        try {
          // A failed response can leave the commit outcome unknown.
          if ((await settings.load()).photoFilename != staged) {
            await store.discard(staged);
          }
        } catch (_) {
          // Keep the copy until its committed reference can be checked.
        }
      }
      rethrow;
    }
    if (previous != null && previous != staged) {
      try {
        await store.discard(previous);
      } on FileSystemException {
        // The committed photo remains usable if cleanup must wait.
      }
    }
  }

  Future<void> _run(
    Future<void> Function() operation, {
    bool onlyOnce = false,
  }) async {
    if (state.busy || (onlyOnce && _recovered)) return;
    state = (busy: true, issue: null);
    PhotoIssue? issue;
    try {
      await operation();
    } on InvalidProfilePhoto {
      issue = PhotoIssue.invalid;
    } on PlatformException catch (error) {
      issue = switch (error.code) {
        'camera_access_denied' ||
        'camera_access_restricted' ||
        'photo_access_denied' ||
        'photo_access_restricted' => PhotoIssue.permission,
        'no_available_camera' => PhotoIssue.cameraUnavailable,
        _ => PhotoIssue.saveFailed,
      };
    } catch (_) {
      issue = PhotoIssue.saveFailed;
    } finally {
      if (ref.mounted) state = (busy: false, issue: issue);
    }
  }
}
