import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/motion.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/presentation/trade_ui.dart';
import '../application/refresh_controller.dart';
import '../domain/quote_set.dart';

class QuoteCredit extends StatelessWidget {
  const QuoteCredit({super.key});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      _credit('Daleelak', Uri.https('getdaleelak.com', '/')),
      _credit('Qintar (قنطار)', Uri.https('qintar.app', '/')),
    ],
  );

  Widget _credit(String label, Uri uri) => TextButton(
    onPressed: () => launchUrl(uri, mode: LaunchMode.externalApplication),
    child: Text(label),
  );
}

class PricesPage extends ConsumerWidget {
  const PricesPage({super.key, this.embedded = false});

  /// True when hosted as a shell tab: the shell already provides the
  /// Scaffold/AppBar, so only the body is returned.
  final bool embedded;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final quoteState = ref.watch(quotesProvider);
    final set = quoteState.asData?.value;
    final failure = ref.watch(quotesProvider.notifier).failure;
    final now = DateTime.now().millisecondsSinceEpoch;
    final scheme = Theme.of(context).colorScheme;
    final body = RefreshIndicator(
      onRefresh: () => ref.read(quotesProvider.notifier).refresh(),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GoldEntrance(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.indicative,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l.priceUnit,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (quoteState.isLoading && set == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (set == null)
                EmptyState(
                  icon: LucideIcons.cloudOff,
                  message: l.unavailable,
                  textKey: const ValueKey('quotes-unavailable'),
                )
              else ...[
                InfoCard(
                  children: [
                    Row(
                      children: [
                        IconBadge(
                          icon: LucideIcons.radioTower,
                          size: 40,
                          iconSize: 19,
                          background: scheme.secondaryContainer,
                          color: scheme.onSecondaryContainer,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${l.source}: ${set.source.name}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        StatusPill(
                          _status(l, set.freshness(now)),
                          color: switch (set.freshness(now)) {
                            Freshness.fresh => scheme.primary,
                            Freshness.stale => scheme.tertiary,
                            _ => scheme.onSurfaceVariant,
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      set.observedAtMs == null
                          ? l.unknown
                          : '${l.updated}: ${l.instant(set.observedAtMs!)}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    Text(
                      '${l.fetched}: ${l.instant(set.fetchedAtMs)}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
                for (final (index, karat) in [24, 21, 18].indexed) ...[
                  const SizedBox(height: 12),
                  InfoCard(
                    delay: Duration(milliseconds: 70 * (index + 1)),
                    children: [
                      _PriceRow(
                        karat: karat,
                        quote: set.prices[karat],
                        labels: l,
                      ),
                    ],
                  ),
                ],
              ],
              if (quoteState.hasError || failure != null) ...[
                const SizedBox(height: 12),
                Text(switch (failure) {
                  QuoteFailure.rateLimit => l.rateLimit,
                  QuoteFailure.timeout => l.timeout,
                  QuoteFailure.storage => l.storageFailed,
                  QuoteFailure.invalid => l.failed,
                  _ => l.offline,
                }),
              ],
              const SizedBox(height: 16),
              GoldEntrance(
                delay: const Duration(milliseconds: 140),
                child: SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: quoteState.isLoading
                        ? null
                        : () => ref.read(quotesProvider.notifier).refresh(),
                    icon: const Icon(LucideIcons.refreshCw),
                    label: Text(l.refresh),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Center(child: QuoteCredit()),
            ],
          ),
        ),
      ),
    );
    if (embedded) return body;
    return Scaffold(
      appBar: AppBar(title: Text(l.prices)),
      body: body,
    );
  }

  String _status(AppLocalizations l, Freshness freshness) =>
      switch (freshness) {
        Freshness.fresh => l.fresh,
        Freshness.stale => l.stale,
        Freshness.unknown => l.unknown,
        Freshness.unavailable => l.unavailable,
      };
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.karat,
    required this.quote,
    required this.labels,
  });
  final int karat;
  final Quote? quote;
  final AppLocalizations labels;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final meta = [
      if (quote?.dealer != null) '${labels.dealer}: ${quote!.dealer}',
      if (quote?.quotedAtMs case final ms?)
        '${labels.updated}: ${labels.instant(ms)}',
    ].join('  ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                labels.karatLabel(karat),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ),
            const Spacer(),
            if (meta.isNotEmpty)
              Flexible(
                child: Text(
                  meta,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _PriceTile(
                icon: LucideIcons.arrowDownToLine,
                label: labels.dealerBuy,
                value: _value(quote?.buy),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PriceTile(
                icon: LucideIcons.arrowUpFromLine,
                label: labels.dealerSell,
                value: _value(quote?.sell),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _value(int? amount) =>
      amount == null ? labels.unavailable : labels.money(amount);
}

class _PriceTile extends StatelessWidget {
  const _PriceTile({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: scheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Public market prices stay visible under privacy masking, which
          // only covers personal figures (see UI_DESIGN.md).
          GoldValueSwitch(
            child: Text(
              value,
              key: ValueKey('price-$label-$value'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
