import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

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
  const PricesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final quoteState = ref.watch(quotesProvider);
    final set = quoteState.asData?.value;
    final failure = ref.watch(quotesProvider.notifier).failure;
    final now = DateTime.now().millisecondsSinceEpoch;
    return Scaffold(
      appBar: AppBar(title: Text(l.prices)),
      body: RefreshIndicator(
        onRefresh: () => ref.read(quotesProvider.notifier).refresh(),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  l.indicative,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  l.priceUnit,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                if (quoteState.isLoading && set == null)
                  const Center(child: CircularProgressIndicator())
                else if (set == null)
                  InfoCard(
                    children: [
                      Text(
                        l.unavailable,
                        key: const ValueKey('quotes-unavailable'),
                      ),
                    ],
                  )
                else ...[
                  InfoCard(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${l.source}: ${set.source.name}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: switch (set.freshness(now)) {
                                      Freshness.fresh => Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                      Freshness.stale => Theme.of(
                                        context,
                                      ).colorScheme.tertiary,
                                      _ => Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    },
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _status(l, set.freshness(now)),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      for (final (index, karat) in [24, 21, 18].indexed) ...[
                        if (index > 0) const Divider(height: 24),
                        _PriceRow(
                          karat: karat,
                          quote: set.prices[karat],
                          labels: l,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    set.observedAtMs == null
                        ? l.unknown
                        : '${l.updated}: ${l.instant(set.observedAtMs!)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '${l.fetched}: ${l.instant(set.fetchedAtMs)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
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
                const SizedBox(height: 8),
                const QuoteCredit(),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: quoteState.isLoading
                        ? null
                        : () => ref.read(quotesProvider.notifier).refresh(),
                    icon: const Icon(LucideIcons.refreshCw),
                    label: Text(l.refresh),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
            Expanded(
              child: Text(
                labels.karatLabel(karat),
                style: theme.textTheme.titleMedium,
              ),
            ),
            if (meta.isNotEmpty)
              Flexible(
                child: Text(
                  meta,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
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
                label: labels.dealerBuy,
                value: _value(quote?.buy),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PriceTile(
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
  const _PriceTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          // Public market prices stay visible under privacy masking, which
          // only covers personal figures (see UI_DESIGN.md).
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
