import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../features/ledger/application/ledger_controller.dart';
import '../../../features/ledger/domain/replay.dart';
import '../../../features/ledger/presentation/trade_ui.dart';
import '../../../features/prices/application/refresh_controller.dart';
import '../../../features/prices/presentation/prices.dart';
import '../../../features/settings/application/preferences.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/amount_text.dart';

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
        final karatResults = {
          for (final karat in karats)
            karat: valuePosition(
              ledger.positions[karat] ?? emptyPosition,
              buys[karat],
            ),
        };
        final gainTone = gainColor(context, 1);
        final lossTone = gainColor(context, -1);
        Color? toneFor(int? amount) =>
            amount == null ? null : (amount < 0 ? lossTone : gainTone);
        return SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: ListView(
                key: ValueKey(home ? 'home-summary' : 'portfolio-summary'),
                padding: const EdgeInsets.all(16),
                children: [
                  if (hidden)
                    InfoCard(
                      children: [
                        FilledButton.icon(
                          icon: const Icon(LucideIcons.eye),
                          label: Text(t.show),
                          onPressed: () async {
                            try {
                              await ref
                                  .read(preferencesProvider.notifier)
                                  .setHideBalances(false);
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(t.failed)),
                                );
                              }
                            }
                          },
                        ),
                      ],
                    )
                  else ...[
                    Container(
                      decoration: BoxDecoration(
                        gradient: goldHeroGradient(context),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!held)
                            Text(
                              hasTrades ? t.closed : t.empty,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          Metric(
                            t.value,
                            t.money(summary.value),
                            emphasis: true,
                          ),
                          const SizedBox(height: 8),
                          Metric(t.weight, t.mass(summary.holdings.mg)),
                          Metric(t.cost, t.money(summary.holdings.cost)),
                          if (summary.holdings.averageCostPerGram
                              case final average?)
                            Metric(t.average, t.money(average)),
                          Metric(
                            t.unrealized,
                            summary.basisPoints == null
                                ? t.money(summary.unrealized, signed: true)
                                : '${t.money(summary.unrealized, signed: true)} (${t.percent(summary.basisPoints!)})',
                            valueColor: summary.value == null
                                ? null
                                : toneFor(summary.unrealized),
                          ),
                          Metric(
                            t.combined,
                            t.money(summary.combined, signed: true),
                            valueColor: summary.value == null
                                ? null
                                : toneFor(summary.combined),
                          ),
                          Metric(
                            t.realized,
                            t.money(summary.holdings.realized, signed: true),
                            valueColor: toneFor(summary.holdings.realized),
                          ),
                          const Divider(height: 24),
                          Metric(
                            t.purchases,
                            t.money(summary.holdings.purchases),
                          ),
                          Metric(
                            t.proceeds,
                            t.money(summary.holdings.proceeds),
                          ),
                        ],
                      ),
                    ),
                    for (final karat in karats)
                      if ((ledger.positions[karat] ?? emptyPosition).mg >
                          0) ...[
                        const SizedBox(height: 12),
                        InfoCard(
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primaryContainer,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    t.karatLabel(karat),
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onPrimaryContainer,
                                        ),
                                  ),
                                ),
                                const Spacer(),
                                Flexible(
                                  child: AmountText(
                                    t.mass(
                                      (ledger.positions[karat] ?? emptyPosition)
                                          .mg,
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Metric(
                              t.cost,
                              t.money(
                                (ledger.positions[karat] ?? emptyPosition).cost,
                              ),
                            ),
                            Metric(
                              t.value,
                              t.money(karatResults[karat]!.value),
                            ),
                            Metric(
                              t.unrealized,
                              karatResults[karat]!.basisPoints == null
                                  ? t.money(
                                      karatResults[karat]!.unrealized,
                                      signed: true,
                                    )
                                  : '${t.money(karatResults[karat]!.unrealized, signed: true)} (${t.percent(karatResults[karat]!.basisPoints!)})',
                              valueColor: karatResults[karat]!.value == null
                                  ? null
                                  : toneFor(karatResults[karat]!.unrealized),
                            ),
                            Metric(
                              t.realized,
                              t.money(
                                (ledger.positions[karat] ?? emptyPosition)
                                    .realized,
                                signed: true,
                              ),
                              valueColor: toneFor(
                                (ledger.positions[karat] ?? emptyPosition)
                                    .realized,
                              ),
                            ),
                          ],
                        ),
                      ],
                  ],
                  const SizedBox(height: 16),
                  EntryActions(
                    hasPurchases: ledger.records.any(
                      (record) => record.trade.kind == Kind.buy,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _QuoteStatus(
                    unavailable: quoteSet == null
                        ? (quoteState.hasError ? t.offline : t.unavailable)
                        : null,
                    source: quoteSet == null ? null : t.source,
                    sourceName: quoteSet?.source.name,
                    updated: quoteSet == null
                        ? null
                        : '${t.updated}: ${quoteSet.observedAtMs == null ? t.unknown : t.instant(quoteSet.observedAtMs!)}',
                    fetched: quoteSet == null
                        ? null
                        : '${t.fetched}: ${t.instant(quoteSet.fetchedAtMs)}',
                  ),
                  const QuoteCredit(),
                  if (home) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        TextButton.icon(
                          key: const ValueKey('refresh-prices'),
                          onPressed: quoteState.isLoading
                              ? null
                              : () =>
                                    ref.read(quotesProvider.notifier).refresh(),
                          icon: const Icon(LucideIcons.refreshCw),
                          label: Text(t.refresh),
                        ),
                        TextButton.icon(
                          onPressed: () => context.push('/prices'),
                          icon: const Icon(LucideIcons.chartLine),
                          label: Text(t.prices),
                        ),
                        TextButton.icon(
                          onPressed: () => context.go('/portfolio'),
                          icon: const Icon(LucideIcons.wallet),
                          label: Text(t.portfolio),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Quote provenance kept as one quiet block under the figures, so the
/// summary itself stays free of source/credit noise.
class _QuoteStatus extends StatelessWidget {
  const _QuoteStatus({
    this.unavailable,
    this.source,
    this.sourceName,
    this.updated,
    this.fetched,
  });
  final String? unavailable, source, sourceName, updated, fetched;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (unavailable != null)
          Text(unavailable!, style: style)
        else ...[
          if (source != null && sourceName != null)
            Text('$source: $sourceName', style: style),
          if (updated != null) Text(updated!, style: style),
          if (fetched != null) Text(fetched!, style: style),
        ],
      ],
    );
  }
}
