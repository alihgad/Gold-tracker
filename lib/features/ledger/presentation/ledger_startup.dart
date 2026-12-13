import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../application/ledger_controller.dart';
import '../../settings/application/preferences.dart';

class LedgerStartup extends ConsumerWidget {
  const LedgerStartup({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(
      ledgerProvider.select((state) => (state.isLoading, state.hasError)),
    );
    final text = AppLocalizations.of(context)!;
    if (status.$1) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(semanticsLabel: text.loading),
        ),
      );
    }
    if (status.$2) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(text.failed),
                  TextButton(
                    onPressed: () {
                      ref.read(ledgerProvider.notifier).retry();
                      ref.invalidate(preferencesProvider);
                    },
                    child: Text(text.retry),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return child;
  }
}
