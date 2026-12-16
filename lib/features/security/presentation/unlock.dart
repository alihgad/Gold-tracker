import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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
  bool _covered = false;
  bool _prompted = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _covered =
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState next) {
    if (next == AppLifecycleState.inactive ||
        next == AppLifecycleState.paused ||
        next == AppLifecycleState.hidden) {
      if (ref.read(lockProvider).asData?.value.busy != true) {
        _prompted = false;
      }
      ref.read(lockProvider.notifier).background();
    }
    setState(() => _covered = next != AppLifecycleState.resumed);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final status = ref.watch(lockProvider);
    final policy = status.asData?.value;
    final hidden = _covered || policy == null || policy.locked || policy.busy;
    if (!_covered &&
        policy != null &&
        policy.locked &&
        !_prompted &&
        !policy.busy) {
      _prompted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_covered) {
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
              child: _covered
                  ? const SizedBox.shrink()
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 96,
                            height: 96,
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
                              LucideIcons.lock,
                              size: 42,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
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
                            FilledButton(
                              onPressed: () => ref
                                  .read(lockProvider.notifier)
                                  .authorize(t.authenticate),
                              child: Text(policy.failed ? t.retry : t.unlock),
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
