import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../application/preferences.dart';
import 'profile.dart';

class WelcomePage extends ConsumerWidget {
  const WelcomePage({super.key, required this.continueTo});

  final String continueTo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context)!;
    return ref
        .watch(preferencesProvider)
        .when(
          loading: () => Center(
            child: CircularProgressIndicator(semanticsLabel: text.loading),
          ),
          error: (_, _) => Center(child: Text(text.storageFailed)),
          data: (preferences) {
            final profileStep = preferences.onboardingStep == 1;
            return Scaffold(
              key: const ValueKey('welcome-page'),
              body: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        Text(
                          profileStep
                              ? text.onboardingSecond
                              : text.onboardingFirst,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            for (var step = 0; step < 2; step++) ...[
                              if (step > 0) const SizedBox(width: 6),
                              Container(
                                width: step == (profileStep ? 1 : 0) ? 24 : 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: step == (profileStep ? 1 : 0)
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context)
                                            .colorScheme
                                            .outlineVariant,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 32),
                        if (!profileStep) ...[
                          Center(
                            child: Container(
                              width: 88,
                              height: 88,
                              decoration: BoxDecoration(
                                gradient: goldHeroGradient(context),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .outlineVariant,
                                ),
                              ),
                              child: Icon(
                                LucideIcons.piggyBank,
                                size: 40,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            text.welcome,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 16),
                          Text(text.language),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              ChoiceChip(
                                key: const ValueKey('onboarding-language-en'),
                                label: Text(text.english),
                                selected:
                                    preferences.locale.languageCode == 'en',
                                onSelected: (_) => _save(
                                  context,
                                  ref
                                      .read(preferencesProvider.notifier)
                                      .setLanguage(const Locale('en')),
                                  text,
                                ),
                              ),
                              ChoiceChip(
                                key: const ValueKey('onboarding-language-ar'),
                                label: Text(text.arabic),
                                selected:
                                    preferences.locale.languageCode == 'ar',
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
                          const SizedBox(height: 24),
                          Text(text.storage),
                        ] else ...[
                          Text(
                            text.profile,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 16),
                          ProfilePhotoField(
                            filename: preferences.photoFilename,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            initialValue: preferences.profileName ?? '',
                            key: const ValueKey('onboarding-name'),
                            decoration: InputDecoration(
                              labelText: text.name,
                              border: const OutlineInputBorder(),
                            ),
                            textCapitalization: TextCapitalization.words,
                            onChanged: (value) => unawaited(
                              _save(
                                context,
                                ref
                                    .read(preferencesProvider.notifier)
                                    .setProfileName(value),
                                text,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            FilledButton(
                              key: const ValueKey('onboarding-next'),
                              onPressed: () => unawaited(
                                profileStep
                                    ? _finish(context, ref)
                                    : _advance(context, ref),
                              ),
                              child: Text(profileStep ? text.done : text.next),
                            ),
                            TextButton(
                              key: const ValueKey('onboarding-skip'),
                              onPressed: () => unawaited(_finish(context, ref)),
                              child: Text(text.skip),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
  }

  Future<void> _advance(BuildContext context, WidgetRef ref) =>
      ref.read(preferencesProvider.notifier).setOnboardingStep(1);

  Future<void> _finish(BuildContext context, WidgetRef ref) async {
    await ref.read(preferencesProvider.notifier).completeOnboarding();
    if (context.mounted) context.go(continueTo);
  }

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
}
