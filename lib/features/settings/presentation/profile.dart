import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:image_picker/image_picker.dart';

import '../../../l10n/app_localizations.dart';
import '../application/preferences.dart';
import '../application/profile_photo.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  late final TextEditingController _name = TextEditingController();
  String? _loadedName;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context)!;
    final ref = this.ref;
    final preferences = ref.watch(preferencesProvider).asData?.value;
    if (preferences != null && _loadedName != preferences.profileName) {
      _loadedName = preferences.profileName;
      _name.text = preferences.profileName ?? '';
    }
    return Scaffold(
      appBar: AppBar(title: Text(text.profile)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsetsDirectional.all(16),
              children: [
                ProfilePhotoField(filename: preferences?.photoFilename),
                const SizedBox(height: 24),
                TextField(
                  key: const ValueKey('profile-name'),
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 80,
                  decoration: InputDecoration(labelText: text.name),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  key: const ValueKey('profile-save'),
                  onPressed: () async {
                    try {
                      await ref
                          .read(preferencesProvider.notifier)
                          .setProfileName(_name.text);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(text.done)));
                      }
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(text.failed)));
                      }
                    }
                  },
                  child: Text(text.save),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ProfilePhotoField extends ConsumerWidget {
  const ProfilePhotoField({super.key, required this.filename});

  final String? filename;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context)!;
    final status = ref.watch(profilePhotoProvider);
    final controller = ref.read(profilePhotoProvider.notifier);
    final placeholder = Container(
      width: 88,
      height: 88,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Icon(
        LucideIcons.user,
        size: 40,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
    final file = switch (filename) {
      final name? => ref.watch(profilePhotoFileProvider(name)).asData?.value,
      null => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: SizedBox.square(
            dimension: 88,
            child: file == null
                ? placeholder
                : ClipOval(
                    child: Image(
                      image: ResizeImage(
                        FileImage(file),
                        width: 256,
                        height: 256,
                        policy: ResizeImagePolicy.fit,
                      ),
                      fit: BoxFit.cover,
                      semanticLabel: text.profile,
                      errorBuilder: (_, _, _) => placeholder,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              key: const ValueKey('profile-camera'),
              onPressed: status.busy
                  ? null
                  : () => controller.pick(ImageSource.camera),
              icon: const Icon(LucideIcons.camera),
              label: Text(text.camera),
            ),
            OutlinedButton.icon(
              key: const ValueKey('profile-gallery'),
              onPressed: status.busy
                  ? null
                  : () => controller.pick(ImageSource.gallery),
              icon: const Icon(LucideIcons.imagePlus),
              label: Text(text.gallery),
            ),
            if (filename != null)
              TextButton(
                key: const ValueKey('profile-remove-photo'),
                onPressed: status.busy ? null : controller.remove,
                child: Text(text.removePhoto),
              ),
          ],
        ),
        if (status.busy) ...[
          const SizedBox(height: 8),
          LinearProgressIndicator(semanticsLabel: text.loading),
        ],
        if (status.issue case final issue?) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(switch (issue) {
              PhotoIssue.permission => text.permission,
              PhotoIssue.cameraUnavailable => text.cameraUnavailable,
              PhotoIssue.invalid => text.invalidPhoto,
              PhotoIssue.saveFailed => text.failed,
            }, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        ],
      ],
    );
  }
}
