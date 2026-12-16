import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';

import '../../../app/motion.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/presentation/trade_ui.dart';
import '../../security/application/lock_controller.dart';
import '../application/backup_controller.dart';
import '../data/restore.dart';

final class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});

  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

final class _BackupPageState extends ConsumerState<BackupPage> {
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(text.backup)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GoldEntrance(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.onErrorContainer
                          .withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconBadge(
                        icon: LucideIcons.triangleAlert,
                        size: 44,
                        iconSize: 20,
                        background: Theme.of(context).colorScheme.surface
                            .withValues(alpha: 0.55),
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          text.loss,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              GoldEntrance(
                delay: const Duration(milliseconds: 70),
                child: SizedBox(
                  height: 58,
                  child: FilledButton.icon(
                    onPressed: busy ? null : _export,
                    icon: const Icon(LucideIcons.lock),
                    label: Text(text.exportFile),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GoldEntrance(
                delay: const Duration(milliseconds: 140),
                child: SizedBox(
                  height: 58,
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : _restore,
                    icon: const Icon(LucideIcons.rotateCcw),
                    label: Text(text.restore),
                  ),
                ),
              ),
              if (busy)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _export() async {
    final text = AppLocalizations.of(context)!;
    if (!await ref.read(lockProvider.notifier).authorize(text.authenticate) ||
        !mounted) {
      return;
    }
    final fields = await _passphraseDialog(confirm: true);
    if (fields == null || !mounted) return;
    await _run(
      () => ref.read(backupControllerProvider).export(fields.$1, fields.$2),
    );
  }

  Future<void> _restore() async {
    final text = AppLocalizations.of(context)!;
    if (!await ref.read(lockProvider.notifier).authorize(text.authenticate) ||
        !mounted) {
      return;
    }
    final fields = await _passphraseDialog(confirm: false);
    if (fields == null || !mounted) return;
    ValidatedBackup backup;
    try {
      setState(() => busy = true);
      backup = await ref
          .read(backupControllerProvider)
          .chooseAndValidate(fields.$1);
    } catch (error) {
      if (mounted) _showError(error);
      return;
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (!mounted) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(text.restore),
        content: Text(
          '${text.replace}\n\n${text.transactions}: ${backup.tradeCount}\n${text.quoteCount}: ${backup.quoteCount}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(text.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(text.restore),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) {
      ref.read(backupControllerProvider).cancelRestore();
      return;
    }
    await _run(() async {
      await ref.read(backupControllerProvider).confirmRestore();
      if (mounted) context.go('/home');
    });
  }

  Future<(String, String)?> _passphraseDialog({required bool confirm}) async {
    final text = AppLocalizations.of(context)!;
    final first = TextEditingController();
    final second = TextEditingController();
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(confirm ? text.exportFile : text.restore),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: first,
                obscureText: true,
                autofocus: true,
                maxLength: 1024,
                decoration: InputDecoration(labelText: text.password),
              ),
              if (confirm)
                TextField(
                  controller: second,
                  obscureText: true,
                  maxLength: 1024,
                  decoration: InputDecoration(labelText: text.repeatPassword),
                ),
              const SizedBox(height: 8),
              Text(text.loss),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(text.cancel),
            ),
            FilledButton(
              onPressed: () {
                if (confirm && first.text != second.text) {
                  update(() {});
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(text.mismatch)));
                  return;
                }
                Navigator.pop(context, (
                  first.text,
                  confirm ? second.text : first.text,
                ));
              },
              child: Text(text.next),
            ),
          ],
        ),
      ),
    );
    first.clear();
    second.clear();
    first.dispose();
    second.dispose();
    return result;
  }

  Future<void> _run(Future<void> Function() operation) async {
    setState(() => busy = true);
    try {
      await operation();
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _showError(Object error) {
    final text = AppLocalizations.of(context)!;
    final message = switch (error) {
      BackupFailure.authentication => text.badBackup,
      BackupFailure.version => text.unsupported,
      BackupFailure.tooLarge => text.tooLarge,
      BackupFailure.passphrase => text.passwordLength,
      BackupFailure.changed => text.changed,
      BackupFailure.cancelled => text.cancel,
      _ => text.invalidBackup,
    };
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
