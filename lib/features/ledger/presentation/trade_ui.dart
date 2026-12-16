import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/amount_text.dart';
import '../data/trade_repository.dart';
import '../domain/replay.dart';

const karats = [24, 21, 18];

/// Retain all digits without converting large amounts through a double.
String inputDecimal(int units, int decimals) {
  final digits = units.abs().toString().padLeft(decimals + 1, '0');
  final split = digits.length - decimals;
  return '${units < 0 ? '-' : ''}${digits.substring(0, split)}.${digits.substring(split)}';
}

extension TradeLabels on AppLocalizations {
  String kindLabel(Kind kind) => kind == Kind.buy ? buy : sell;
  String modeLabel(InputMode mode) =>
      mode == InputMode.perGram ? perGram : total;
  String karatLabel(int purity) => '$karat ${digits('$purity')}';
  String digits(String raw) => localeName.startsWith('ar')
      ? raw
            .replaceAllMapped(
              RegExp('[0-9]'),
              (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)],
            )
            .replaceAll('.', '٫')
            .replaceAll(',', '٬')
      : raw;

  String _format(
    int units,
    int decimals,
    String suffix, {
    bool signed = false,
  }) {
    var numeric = inputDecimal(units, decimals);
    if (decimals == 3) numeric = numeric.replaceFirst(RegExp(r'\.?0+$'), '');
    final grouped = numeric.replaceAllMapped(
      RegExp(r'\d(?=(?:\d{3})+\.)'),
      (m) => '${m[0]},',
    );
    return '\u2066${signed && units > 0 ? '+' : ''}${digits(grouped)}\u2069 $suffix';
  }

  String money(int? amount, {bool signed = false}) => amount == null
      ? unavailable
      : _format(amount, 2, currency, signed: signed);
  String mass(int mg) => _format(mg, 3, grams);
  String percent(int bp) =>
      _format(bp, 2, localeName.startsWith('ar') ? '٪' : '%', signed: true);
  String instant(int ms) =>
      DateFormat.yMMMd(localeName)
          .add_jm()
          .format(DateTime.fromMillisecondsSinceEpoch(ms));

  String tradeError(Object e) => switch (e) {
    TradeConflict.revisionChanged => changed,
    TradeConflict.notFound => missingRecord,
    Oversell() => historyConflict,
    RangeError() => overflow,
    _ => failed,
  };
}

class EntryActions extends StatelessWidget {
  const EntryActions({super.key, required this.hasPurchases});
  final bool hasPurchases;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                key: const ValueKey('new-buy'),
                onPressed: () => context.push('/trade/new'),
                icon: const Icon(LucideIcons.plus),
                label: Text(t.buy),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('new-sell'),
                onPressed: hasPurchases
                    ? () => context.push('/trade/new?kind=sell')
                    : null,
                icon: const Icon(LucideIcons.trendingDown),
                label: Text(t.sell),
              ),
            ),
          ],
        ),
        if (!hasPurchases) ...[
          const SizedBox(height: 8),
          Text(
            t.firstBuy,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// One labelled value. Rows align label and amount on a single line so a
/// summary can be scanned top-to-bottom; [emphasis] keeps the stacked
/// label-above-large-value form reserved for the headline figure.
class Metric extends StatelessWidget {
  const Metric(
    this.label,
    this.amount, {
    super.key,
    this.emphasis = false,
    this.valueColor,
  });
  final String label, amount;
  final bool emphasis;
  final Color? valueColor;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final valueStyle =
        (emphasis ? theme.textTheme.headlineSmall : theme.textTheme.bodyLarge)
            ?.copyWith(
              fontWeight: FontWeight.w600,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            );
    if (emphasis) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          AmountText(amount, style: valueStyle),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Flexible(child: AmountText(amount, style: valueStyle)),
        ],
      ),
    );
  }
}

class InfoCard extends StatelessWidget {
  const InfoCard({super.key, required this.children, this.tinted = false});
  final List<Widget> children;
  final bool tinted;
  @override
  Widget build(BuildContext context) {
    final card = Card(
      color: tinted ? Theme.of(context).colorScheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return card;
    return card
        .animate()
        .fadeIn(duration: 250.ms, curve: Curves.easeOut)
        .slideY(begin: 0.04, end: 0, duration: 250.ms, curve: Curves.easeOut);
  }
}

void leaveTrade(BuildContext context, {String fallback = '/transactions'}) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}

Future<bool> confirmTrade(
  BuildContext context,
  String question,
  String action,
) async {
  final t = AppLocalizations.of(context)!;
  return await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(question),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(t.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(
                action,
                style: TextStyle(color: Theme.of(dialog).colorScheme.error),
              ),
            ),
          ],
        ),
      ) ??
      false;
}
