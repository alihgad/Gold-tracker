import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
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

class PricesPage extends ConsumerStatefulWidget {
  const PricesPage({super.key});

  @override
  ConsumerState<PricesPage> createState() => _PricesPageState();
}

class _PricesPageState extends ConsumerState<PricesPage>
    with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startForegroundChecks();
  }

  void _startForegroundChecks() {
    _timer?.cancel();
    unawaited(ref.read(quotesProvider.notifier).refresh());
    _timer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        unawaited(ref.read(quotesProvider.notifier).refresh());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(quotesProvider.notifier).refresh());
      _timer ??= Timer.periodic(
        const Duration(minutes: 5),
        (_) => unawaited(ref.read(quotesProvider.notifier).refresh()),
      );
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final quoteState = ref.watch(quotesProvider);
    final set = quoteState.asData?.value;
    final now = DateTime.now().millisecondsSinceEpoch;
    return Scaffold(
      appBar: AppBar(title: Text(l.prices)),
      body: RefreshIndicator(
        onRefresh: () => ref.read(quotesProvider.notifier).refresh(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l.indicative),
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
                    : '${l.updated}: ${DateTime.fromMillisecondsSinceEpoch(set.observedAtMs!, isUtc: true).toLocal()}',
              ),
              Text(
                '${l.fetched}: ${DateTime.fromMillisecondsSinceEpoch(set.fetchedAtMs, isUtc: true).toLocal()}',
              ),
            ],
            if (quoteState.hasError && set != null) Text(l.offline),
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
    child: ListTile(
      title: Text('$karatKaratLabel'),
      subtitle: quote?.dealer == null
          ? null
          : Text('${labels.dealer}: ${quote!.dealer}'),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${labels.dealerBuy}: ${_value(quote?.buy)} ${labels.priceUnit}',
          ),
          Text(
            '${labels.dealerSell}: ${_value(quote?.sell)} ${labels.priceUnit}',
          ),
        ],
      ),
    ),
  );

  String get karatKaratLabel => '$karatKarat';
  String get karatKarat => '${karat}K';
  String _value(int? amount) => amount == null
      ? labels.unavailable
      : '${(amount / 100).toStringAsFixed(2)} EGP/g';
}
