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
    final quoteState = ref.watch(quotesProvider);
    final quoteSet = quoteState.asData?.value;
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
              EntryActions(
                hasPurchases: state.asData?.value.records.any(
                      (r) => r.trade.kind == Kind.buy,
                    ) ??
                    false,
              ),
              const SizedBox(height: 16),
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
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(t.failed)));
                        }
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
                        hasTrades ? t.closed : t.empty,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    Metric(
                      t.weight,
                      t.mass(summary.holdings.mg),
                      emphasis: true,
                    ),
                    Metric(t.cost, t.money(summary.holdings.cost)),
                    if (summary.holdings.averageCostPerGram case final average?)
                      Metric(t.average, t.money(average)),
                    Metric(t.value, t.money(summary.value)),
                    Metric(
                      t.unrealized,
                      summary.basisPoints == null
                          ? t.money(summary.unrealized, signed: true)
                          : '${t.money(summary.unrealized, signed: true)} · ${t.percent(summary.basisPoints!)}',
                    ),
                    Metric(t.combined, t.money(summary.combined, signed: true)),
                    Metric(
                      t.realized,
                      t.money(summary.holdings.realized, signed: true),
                    ),
                    Metric(t.purchases, t.money(summary.holdings.purchases)),
                    Metric(t.proceeds, t.money(summary.holdings.proceeds)),
                  ],
                ),
                for (final karat in karats)
                  if ((ledger.positions[karat]?.mg ?? 0) > 0) ...[
                    const SizedBox(height: 12),
                    InfoCard(
                      children: [
                        Text(t.karatLabel(karat), style: Theme.of(context).textTheme.titleMedium),
                        Metric(t.weight, t.mass(ledger.positions[karat]!.mg)),
                        Metric(t.cost, t.money(ledger.positions[karat]!.cost)),
                        Metric(t.value, t.money(valuePosition(ledger.positions[karat]!, buys[karat]).value)),
                        Metric(t.realized, t.money(ledger.positions[karat]!.realized, signed: true)),
                      ],
                    ),
                  ],
              ],
              if (home) ...[
                if (quoteSet == null)
                  Text(quoteState.hasError ? t.offline : t.unavailable)
                else ...[
                  Text('${t.source}: ${quoteSet.source.name}'),
                  Text('${t.updated}: ${quoteSet.observedAtMs == null ? t.unknown : t.instant(quoteSet.observedAtMs!)}'),
                  Text('${t.fetched}: ${t.instant(quoteSet.fetchedAtMs)}'),
                ],
                TextButton.icon(
                  key: const ValueKey('refresh-prices'),
                  onPressed: quoteState.isLoading ? null : () => ref.read(quotesProvider.notifier).refresh(),
                  icon: const Icon(Icons.refresh),
                  label: Text(t.refresh),
                ),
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
