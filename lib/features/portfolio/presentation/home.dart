import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/motion.dart';
import '../../../app/theme.dart';
import '../../../features/ledger/application/ledger_controller.dart';
import '../../../features/ledger/domain/replay.dart';
import '../../../features/ledger/presentation/trade_ui.dart';
import '../../../features/prices/application/refresh_controller.dart';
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
    final preferences = ref.watch(preferencesProvider).asData?.value;
    final hidden = preferences?.hideBalances ?? true;
    final buys = ref.watch(dealerBuysProvider);
    final quoteState = ref.watch(quotesProvider);
    final quoteSet = quoteState.asData?.value;
    return state.when(
      loading: () =>
          Center(child: CircularProgressIndicator(semanticsLabel: t.loading)),
      error: (_, _) => Center(
        child: GoldEntrance(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconBadge(
                icon: LucideIcons.cloudOff,
                size: 72,
                iconSize: 32,
                background: Theme.of(context).colorScheme.errorContainer,
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
              const SizedBox(height: 16),
              Text(t.failed),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => ref.read(ledgerProvider.notifier).retry(),
                child: Text(t.retry),
              ),
            ],
          ),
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
        final heldKarats = [
          for (final karat in karats)
            if ((ledger.positions[karat] ?? emptyPosition).mg > 0) karat,
        ];
        final greeting = (!home || hidden) ? null : preferences?.profileName;
        // Two-column tile grid keeps the merged Home page to one screen
        // in normal cases; the ListView remains the fallback at small
        // sizes / 200% text.
        final average = summary.holdings.averageCostPerGram;
        final unrealizedText = summary.basisPoints == null
            ? t.money(summary.unrealized, signed: true)
            : '${t.money(summary.unrealized, signed: true)} (${t.percent(summary.basisPoints!)})';
        final metricTiles = <Widget>[
          _MetricTile(
            t.unrealized,
            unrealizedText,
            valueColor: summary.value == null
                ? null
                : toneFor(summary.unrealized),
          ),
          _MetricTile(
            t.combined,
            t.money(summary.combined, signed: true),
            valueColor: summary.value == null
                ? null
                : toneFor(summary.combined),
          ),
          _MetricTile(
            t.realized,
            t.money(summary.holdings.realized, signed: true),
            valueColor: toneFor(summary.holdings.realized),
          ),
          _MetricTile(t.purchases, t.money(summary.holdings.purchases)),
          _MetricTile(t.proceeds, t.money(summary.holdings.proceeds)),
          if (average != null) _MetricTile(t.average, t.money(average)),
        ];
        return SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: ListView(
                key: ValueKey(home ? 'home-summary' : 'portfolio-summary'),
                padding: const EdgeInsets.all(16),
                children: [
                  if (greeting != null && greeting.isNotEmpty) ...[
                    GoldEntrance(
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            child: Text(
                              greeting[0].toUpperCase(),
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              greeting,
                              style: Theme.of(context).textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (hidden)
                    InfoCard(
                      children: [
                        const Center(
                          child: IconBadge(
                            icon: LucideIcons.eyeOff,
                            size: 64,
                            iconSize: 28,
                          ),
                        ),
                        const SizedBox(height: 16),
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
                    GoldEntrance(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: goldHeroGradient(context),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).colorScheme.primary
                                  .withValues(alpha: 0.18),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: Stack(
                            children: [
                              PositionedDirectional(
                                top: -55,
                                end: -55,
                                child: ExcludeSemantics(
                                  child: Container(
                                    width: 150,
                                    height: 150,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary
                                            .withValues(alpha: 0.25),
                                        width: 18,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (!held)
                                      Text(
                                        hasTrades ? t.closed : t.empty,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                    Metric(
                                      t.value,
                                      t.money(summary.value),
                                      emphasis: true,
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _HeroChip(
                                            icon: LucideIcons.scale,
                                            value: t.mass(summary.holdings.mg),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: _HeroChip(
                                            icon: LucideIcons.wallet,
                                            value: t.money(
                                              summary.holdings.cost,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    for (
                                      var tileIndex = 0;
                                      tileIndex < metricTiles.length;
                                      tileIndex += 2
                                    ) ...[
                                      if (tileIndex > 0)
                                        const SizedBox(height: 8),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: metricTiles[tileIndex],
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child:
                                                tileIndex + 1 <
                                                    metricTiles.length
                                                ? metricTiles[tileIndex + 1]
                                                : const SizedBox.shrink(),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (home && heldKarats.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      GoldEntrance(
                        delay: const Duration(milliseconds: 70),
                        child: SectionHeader(
                          t.portfolio,
                          icon: LucideIcons.wallet,
                        ),
                      ),
                    ],
                    for (final (heldIndex, karat) in heldKarats.indexed) ...[
                      const SizedBox(height: 12),
                      InfoCard(
                        delay: Duration(milliseconds: 90 * (heldIndex + 1)),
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
                                  style: Theme.of(context).textTheme.labelLarge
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
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                              ),
                            ],
                          ),
                          if (summary.holdings.mg > 0) ...[
                            const SizedBox(height: 12),
                            ExcludeSemantics(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value:
                                      (ledger.positions[karat] ?? emptyPosition)
                                          .mg /
                                      summary.holdings.mg,
                                  minHeight: 6,
                                  backgroundColor: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  valueColor: AlwaysStoppedAnimation(
                                    Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _MetricTile(
                                  t.cost,
                                  t.money(
                                    (ledger.positions[karat] ?? emptyPosition)
                                        .cost,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _MetricTile(
                                  t.value,
                                  t.money(karatResults[karat]!.value),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _MetricTile(
                                  t.unrealized,
                                  karatResults[karat]!.basisPoints == null
                                      ? t.money(
                                          karatResults[karat]!.unrealized,
                                          signed: true,
                                        )
                                      : '${t.money(karatResults[karat]!.unrealized, signed: true)} (${t.percent(karatResults[karat]!.basisPoints!)})',
                                  valueColor: karatResults[karat]!.value == null
                                      ? null
                                      : toneFor(
                                          karatResults[karat]!.unrealized,
                                        ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _MetricTile(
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
                              ),
                            ],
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
                  const SizedBox(height: 12),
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
                  // No refresh/prices buttons or credit line here: the
                  // Prices tab owns live quotes, refresh and attribution.
                  // Keeping Home to hero + actions + one slim status row
                  // is what lets it fit one screen without scrolling.
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Icon + figure chip on the gold hero card.
class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.value});
  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Flexible(
            child: AmountText(
              value,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact labelled figure for the two-column summary grid. The value is
/// privacy-masked via [AmountText] and crossfades on refresh; `FittedBox`
/// keeps long amounts inside the tile at large text scales instead of
/// overflowing.
class _MetricTile extends StatelessWidget {
  const _MetricTile(this.label, this.value, {this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: GoldValueSwitch(
              child: AmountText(
                value,
                key: ValueKey('metric-$label-$value'),
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: valueColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Quote provenance kept as one slim row under the actions (no card
/// chrome), so the merged Home page fits one screen without scrolling.
/// Full source/freshness detail and attribution live on the Prices tab.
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
    final lines = [
      ?unavailable,
      if (source != null && sourceName != null) '$source: $sourceName',
      ?updated,
      ?fetched,
    ];
    if (lines.isEmpty) return const SizedBox.shrink();
    return GoldEntrance(
      delay: const Duration(milliseconds: 140),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBadge(
              icon: unavailable != null
                  ? LucideIcons.cloudOff
                  : LucideIcons.radioTower,
              size: 36,
              iconSize: 17,
              background: unavailable != null
                  ? Theme.of(context).colorScheme.errorContainer
                  : Theme.of(context).colorScheme.secondaryContainer,
              color: unavailable != null
                  ? Theme.of(context).colorScheme.onErrorContainer
                  : Theme.of(context).colorScheme.onSecondaryContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [for (final line in lines) Text(line, style: style)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
