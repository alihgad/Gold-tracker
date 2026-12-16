import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/motion.dart';
import '../../../app/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../application/lock_controller.dart';

class PrivacyGate extends ConsumerStatefulWidget {
  const PrivacyGate({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<PrivacyGate> createState() => _GateState();
}

class _GateState extends ConsumerState<PrivacyGate>
    with WidgetsBindingObserver {
  bool _prompted = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState next) {
    // Screenshot/recents blanking was removed by explicit user decision
    // (2026-12-16). Backgrounding still locks the policy immediately when
    // the biometric lock is enabled; with the lock off, nothing covers
    // the screen (screenshots and the app switcher behave normally).
    if (next == AppLifecycleState.inactive ||
        next == AppLifecycleState.paused ||
        next == AppLifecycleState.hidden) {
      if (ref.read(lockProvider).asData?.value.busy != true) {
        _prompted = false;
      }
      ref.read(lockProvider.notifier).background();
    } else if (next == AppLifecycleState.resumed) {
      // Rebuild so the auto-prompt check below runs on return.
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final status = ref.watch(lockProvider);
    final policy = status.asData?.value;
    final hidden = policy == null || policy.locked || policy.busy;
    if (policy != null && policy.locked && !_prompted && !policy.busy) {
      _prompted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(ref.read(lockProvider.notifier).authorize(t.authenticate));
        }
      });
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: hidden,
          child: ExcludeFocus(
            excluding: hidden,
            child: TickerMode(enabled: !hidden, child: widget.child),
          ),
        ),
        if (hidden)
          Material(
            color: Theme.of(context).colorScheme.surface,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GoldEntrance(
                      child: Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          gradient: goldHeroGradient(context),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).colorScheme.primary
                                  .withValues(alpha: 0.25),
                              blurRadius: 28,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Icon(
                          LucideIcons.lock,
                          size: 44,
                          color: Theme.of(context)
                              .colorScheme
                              .onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (status.hasError) ...[
                      Text(t.lockFailed),
                      TextButton(
                        onPressed: () {
                          _prompted = false;
                          ref.invalidate(lockProvider);
                        },
                        child: Text(t.retry),
                      ),
                    ] else if (policy == null || policy.busy)
                      CircularProgressIndicator(semanticsLabel: t.loading)
                    else ...[
                      Text(
                        t.authenticate,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (policy.failed) ...[
                        const SizedBox(height: 8),
                        Text(t.enroll, textAlign: TextAlign.center),
                      ],
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        icon: const Icon(LucideIcons.fingerprint),
                        onPressed: () => ref
                            .read(lockProvider.notifier)
                            .authorize(t.authenticate),
                        label: Text(policy.failed ? t.retry : t.unlock),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
