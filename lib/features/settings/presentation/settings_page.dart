import '../../security/application/lock_controller.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';

import '../application/preferences.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/presentation/trade_ui.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context)!;
    final policy = ref.watch(lockProvider).asData?.value;
    return Scaffold(
      appBar: AppBar(title: Text(text.settings)),
      body: ref
          .watch(preferencesProvider)
          .when(
            loading: () => Center(
              child: CircularProgressIndicator(semanticsLabel: text.loading),
            ),
            error: (_, _) => Center(child: Text(text.storageFailed)),
            data: (preferences) => Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: ListView(
                  key: const ValueKey('settings-page'),
                  padding: const EdgeInsets.all(16),
                  children: [
                    InfoCard(
                      children: [
                        ListTile(
                          key: const ValueKey('settings-profile'),
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 24,
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            child: preferences.profileName == null
                                ? Icon(
                                    LucideIcons.user,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer,
                                  )
                                : Text(
                                    preferences.profileName![0].toUpperCase(),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onPrimaryContainer,
                                        ),
                                  ),
                          ),
                          title: Text(text.profile),
                          subtitle: preferences.profileName == null
                              ? null
                              : Text(preferences.profileName!),
                          trailing: const Icon(LucideIcons.chevronRight),
                          onTap: () => context.go('/profile'),
                        ),
                        const Divider(height: 1),
                        SwitchListTile.adaptive(
                          key: const ValueKey('privacy-toggle'),
                          contentPadding: EdgeInsets.zero,
                          secondary: Icon(
                            preferences.hideBalances
                                ? LucideIcons.eyeOff
                                : LucideIcons.eye,
                          ),
                          title: Text(
                            preferences.hideBalances ? text.show : text.hide,
                          ),
                          value: preferences.hideBalances,
                          onChanged: (hidden) => _save(
                            context,
                            ref
                                .read(preferencesProvider.notifier)
                                .setHideBalances(hidden),
                            text,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    InfoCard(
                      delay: const Duration(milliseconds: 70),
                      children: [
                        SectionHeader(
                          text.language,
                          icon: LucideIcons.languages,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              key: const ValueKey('language-en'),
                              avatar: const Icon(LucideIcons.globe, size: 18),
                              label: Text(text.english),
                              selected: preferences.locale.languageCode == 'en',
                              onSelected: (_) => _save(
                                context,
                                ref
                                    .read(preferencesProvider.notifier)
                                    .setLanguage(const Locale('en')),
                                text,
                              ),
                            ),
                            ChoiceChip(
                              key: const ValueKey('language-ar'),
                              avatar: const Icon(
                                LucideIcons.languages,
                                size: 18,
                              ),
                              label: Text(text.arabic),
                              selected: preferences.locale.languageCode == 'ar',
                              onSelected: (_) => _save(
                                context,
                                ref
                                    .read(preferencesProvider.notifier)
                                    .setLanguage(const Locale('ar')),
                                text,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    InfoCard(
                      delay: const Duration(milliseconds: 140),
                      children: [
                        SectionHeader(text.theme, icon: LucideIcons.sunMoon),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final mode in ThemeMode.values)
                              ChoiceChip(
                                key: ValueKey('theme-${mode.name}'),
                                avatar: Icon(_themeIcon(mode), size: 18),
                                label: Text(_themeLabel(text, mode)),
                                selected: preferences.themeMode == mode,
                                onSelected: (_) => _save(
                                  context,
                                  ref
                                      .read(preferencesProvider.notifier)
                                      .setTheme(mode),
                                  text,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    InfoCard(
                      delay: const Duration(milliseconds: 210),
                      children: [
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          secondary: const Icon(LucideIcons.fingerprint),
                          title: Text(text.lock),
                          value: policy?.enabled ?? false,
                          onChanged: policy == null || policy.busy
                              ? null
                              : (enabled) async {
                                  final ok = await ref
                                      .read(lockProvider.notifier)
                                      .configure(enabled, text.authenticate);
                                  if (!ok && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(text.enroll)),
                                    );
                                  }
                                },
                        ),
                        const Divider(height: 1),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(LucideIcons.archive),
                          trailing: const Icon(LucideIcons.chevronRight),
                          title: Text(text.backup),
                          onTap: () => context.push('/backup'),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsetsDirectional.only(top: 12),
                          child: Text(
                            text.storage,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
  }

  IconData _themeIcon(ThemeMode mode) => switch (mode) {
    ThemeMode.system => LucideIcons.smartphone,
    ThemeMode.light => LucideIcons.sun,
    ThemeMode.dark => LucideIcons.moon,
  };

  Future<void> _save(
    BuildContext context,
    Future<void> operation,
    AppLocalizations text,
  ) async {
    try {
      await operation;
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(text.failed)));
      }
    }
  }

  String _themeLabel(AppLocalizations text, ThemeMode mode) => switch (mode) {
    ThemeMode.system => text.system,
    ThemeMode.light => text.light,
    ThemeMode.dark => text.dark,
  };
}
