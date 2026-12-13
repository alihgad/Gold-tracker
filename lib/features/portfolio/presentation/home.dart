import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../features/ledger/application/ledger_controller.dart';
import '../../../features/ledger/domain/replay.dart';
import '../../../features/ledger/presentation/trade_ui.dart';
import '../../../features/prices/application/refresh_controller.dart';
import '../../../features/prices/presentation/prices.dart';
import '../../../features/settings/application/preferences.dart';
import '../../../l10n/app_localizations.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      const PortfolioSummary(home: true);
}

class PortfolioSummary extends ConsumerWidget {
  const PortfolioSummary({super.key, required this.home});
  final bool home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final state = ref.watch(ledgerProvider);
    final hidden =
        ref.watch(preferencesProvider).asData?.value.hideBalances ?? true;
    final buys = ref.watch(dealerBuysProvider);
    return state.when(
      loading: () =>
          Center(child: CircularProgressIndicator(semanticsLabel: t.loading)),
      error: (_, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t.failed),
            TextButton(
              onPressed: () => ref.read(ledgerProvider.notifier).retry(),
              child: Text(t.retry),
            ),
          ],
        ),
      ),
      data: (ledger) {
        final summary = value(ledger.positions, buys);
        final held = summary.holdings.mg > 0;
        final hasTrades = ledger.records.isNotEmpty;
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (hidden)
                Center(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.visibility_outlined),
                    label: Text(t.show),
                    onPressed: () async {
                      try {
                        await ref
                            .read(preferencesProvider.notifier)
                            .setHideBalances(false);
                      } catch (_) {
                        if (context.mounted)
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(t.failed)));
                      }
                    },
                  ),
                )
              else ...[
                InfoCard(
                  tinted: true,
                  children: [
                    if (!held)
                      Text(
                        hasTrades ? t.closed : t.noPosition,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    if (held) ...[
                      Metric(
                        t.weight,
                        t.mass(summary.holdings.mg),
                        emphasis: true,
                      ),
                      Metric(t.cost, t.money(summary.holdings.cost)),
                      if (summary.holdings.averageCostPerGram
                          case final average?)
                        Metric(t.average, t.money(average)),
                      Metric(t.value, t.money(summary.value)),
                      Metric(
                        t.unrealized,
                        t.money(summary.unrealized, signed: true),
                      ),
                      Metric(
                        t.combined,
                        t.money(summary.combined, signed: true),
                      ),
                    ],
                    Metric(
                      t.realized,
                      t.money(summary.holdings.realized, signed: true),
                    ),
                    if (summary.holdings.cost > 0)
                      Metric(t.purchases, t.money(summary.holdings.purchases)),
                    if (summary.holdings.proceeds > 0)
                      Metric(t.proceeds, t.money(summary.holdings.proceeds)),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              EntryActions(
                hasPurchases: ledger.records.any(
                  (r) => r.trade.kind == Kind.buy,
                ),
              ),
              if (home) ...[
                const SizedBox(height: 16),
                const QuoteCredit(),
                TextButton.icon(
                  onPressed: () => context.push('/prices'),
                  icon: const Icon(Icons.show_chart),
                  label: Text(t.prices),
                ),
                TextButton.icon(
                  onPressed: () => context.go('/portfolio'),
                  icon: const Icon(Icons.account_balance_wallet_outlined),
                  label: Text(t.portfolio),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
