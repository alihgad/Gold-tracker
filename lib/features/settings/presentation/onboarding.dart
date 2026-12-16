import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';

import '../../../app/motion.dart';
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
            final scheme = Theme.of(context).colorScheme;
            return Scaffold(
              key: const ValueKey('welcome-page'),
              body: Stack(
                children: [
                  PositionedDirectional(
                    top: -90,
                    end: -70,
                    child: ExcludeSemantics(
                      child: Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: scheme.primaryContainer.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    bottom: -110,
                    start: -60,
                    child: ExcludeSemantics(
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: scheme.surfaceContainerHighest.withValues(
                            alpha: 0.7,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    profileStep
                                        ? text.onboardingSecond
                                        : text.onboardingFirst,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                                for (var step = 0; step < 2; step++) ...[
                                  if (step > 0) const SizedBox(width: 6),
                                  AnimatedContainer(
                                    duration: goldMicroDuration,
                                    curve: goldCurve,
                                    width: step == (profileStep ? 1 : 0)
                                        ? 28
                                        : 10,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: step == (profileStep ? 1 : 0)
                                          ? scheme.primary
                                          : scheme.outlineVariant,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 24),
                            AnimatedSwitcher(
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : goldEnterDuration,
                              reverseDuration: goldExitDuration,
                              layoutBuilder: (current, previous) => Stack(
                                alignment: Alignment.topCenter,
                                children: [...previous, current!],
                              ),
                              transitionBuilder: (child, animation) =>
                                  FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position:
                                          Tween<Offset>(
                                            begin: const Offset(0, 0.05),
                                            end: Offset.zero,
                                          ).animate(
                                            CurvedAnimation(
                                              parent: animation,
                                              curve: goldCurve,
                                            ),
                                          ),
                                      child: child,
                                    ),
                                  ),
                              child: KeyedSubtree(
                                key: ValueKey('onboarding-step-$profileStep'),
                                child: profileStep
                                    ? _profileStep(context, ref, text)
                                    : _welcomeStep(context, ref, text),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 56,
                                    child: FilledButton(
                                      key: const ValueKey('onboarding-next'),
                                      onPressed: () => unawaited(
                                        profileStep
                                            ? _finish(context, ref)
                                            : _advance(context, ref),
                                      ),
                                      child: Text(
                                        profileStep ? text.done : text.next,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton(
                                  key: const ValueKey('onboarding-skip'),
                                  onPressed: () =>
                                      unawaited(_finish(context, ref)),
                                  child: Text(text.skip),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
  }

  Widget _welcomeStep(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations text,
  ) {
    final preferences = ref.read(preferencesProvider).asData!.value;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: GoldEntrance(
            child: Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                gradient: goldHeroGradient(context),
                shape: BoxShape.circle,
                border: Border.all(color: scheme.outlineVariant),
                boxShadow: [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.2),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(
                LucideIcons.coins,
                size: 46,
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          text.welcome,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 24),
        Text(text.language, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _LanguageOption(
                optionKey: const ValueKey('onboarding-language-en'),
                icon: LucideIcons.globe,
                label: text.english,
                selected: preferences.locale.languageCode == 'en',
                onTap: () => _save(
                  context,
                  ref
                      .read(preferencesProvider.notifier)
                      .setLanguage(const Locale('en')),
                  text,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _LanguageOption(
                optionKey: const ValueKey('onboarding-language-ar'),
                icon: LucideIcons.languages,
                label: text.arabic,
                selected: preferences.locale.languageCode == 'ar',
                onTap: () => _save(
                  context,
                  ref
                      .read(preferencesProvider.notifier)
                      .setLanguage(const Locale('ar')),
                  text,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          text.storage,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _profileStep(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations text,
  ) {
    final preferences = ref.read(preferencesProvider).asData!.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(text.profile, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        ProfilePhotoField(filename: preferences.photoFilename),
        const SizedBox(height: 16),
        TextFormField(
          initialValue: preferences.profileName ?? '',
          key: const ValueKey('onboarding-name'),
          decoration: InputDecoration(
            labelText: text.name,
            prefixIcon: const Icon(LucideIcons.user),
          ),
          textCapitalization: TextCapitalization.words,
          onChanged: (value) => unawaited(
            _save(
              context,
              ref.read(preferencesProvider.notifier).setProfileName(value),
              text,
            ),
          ),
        ),
      ],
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

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.optionKey,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key optionKey;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = selected
        ? scheme.onPrimaryContainer
        : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: AnimatedContainer(
        duration: goldMicroDuration,
        curve: goldCurve,
        height: 72,
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer : scheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          key: optionKey,
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: foreground),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: selected ? foreground : scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
