import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l.indicative),
            Text(l.priceUnit),
            const SizedBox(height: 12),
            if (quoteState.isLoading && set == null)
              const Center(child: CircularProgressIndicator())
            else if (set == null)
              Text(l.unavailable, key: const ValueKey('quotes-unavailable'))
            else ...[
              Text('${l.source}: ${set.source.name}'),
              Text(_status(l, set.freshness(now))),
              for (final karat in [24, 21, 18])
                _PriceRow(karat: karat, quote: set.prices[karat], labels: l),
              Text(
                set.observedAtMs == null
                    ? l.unknown
                    : '${l.updated}: ${l.instant(set.observedAtMs!)}',
              ),
              Text('${l.fetched}: ${l.instant(set.fetchedAtMs)}'),
            ],
            if (quoteState.hasError || failure != null)
              Text(switch (failure) {
                QuoteFailure.rateLimit => l.rateLimit,
                QuoteFailure.timeout => l.timeout,
                QuoteFailure.storage => l.storageFailed,
                QuoteFailure.invalid => l.failed,
                _ => l.offline,
              }),
            const QuoteCredit(),
            TextButton.icon(
              onPressed: quoteState.isLoading
                  ? null
                  : () => ref.read(quotesProvider.notifier).refresh(),
              icon: const Icon(Icons.refresh),
              label: Text(l.refresh),
            ),
          ],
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
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            labels.karatLabel(karat),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (quote?.quotedAtMs case final ms?)
            Text('${labels.updated}: ${labels.instant(ms)}'),
          if (quote?.dealer != null) Text('${labels.dealer}: ${quote!.dealer}'),
          const SizedBox(height: 8),
          Text('${labels.dealerBuy}: ${_value(quote?.buy)}'),
          Text('${labels.dealerSell}: ${_value(quote?.sell)}'),
        ],
      ),
    ),
  );

  String _value(int? amount) =>
      amount == null ? labels.unavailable : labels.money(amount);
}
