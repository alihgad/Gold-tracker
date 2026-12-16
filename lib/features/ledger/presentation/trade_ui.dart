import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:intl/intl.dart';

import '../../../app/motion.dart';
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
    return GoldEntrance(
      delay: const Duration(milliseconds: 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: FilledButton.icon(
                    key: const ValueKey('new-buy'),
                    onPressed: () => context.push('/trade/new'),
                    icon: const Icon(LucideIcons.plus),
                    label: Text(t.buy),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: OutlinedButton.icon(
                    key: const ValueKey('new-sell'),
                    onPressed: hasPurchases
                        ? () => context.push('/trade/new?kind=sell')
                        : null,
                    icon: const Icon(LucideIcons.trendingDown),
                    label: Text(t.sell),
                  ),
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
      ),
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
    // Values crossfade in place when a refresh changes them; the incoming
    // amount is on screen from the first frame.
    final animatedValue = GoldValueSwitch(
      child: AmountText(
        amount,
        key: ValueKey('metric-$label-$amount'),
        style: valueStyle,
      ),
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
          animatedValue,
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
          Flexible(child: animatedValue),
        ],
      ),
    );
  }
}

class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.children,
    this.tinted = false,
    this.delay = Duration.zero,
  });
  final List<Widget> children;
  final bool tinted;

  /// Stagger offset for sibling cards entering together (60-70ms steps).
  final Duration delay;
  @override
  Widget build(BuildContext context) {
    final card = Card(
      color: tinted ? Theme.of(context).colorScheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
    return GoldEntrance(delay: delay, child: card);
  }
}

/// Tinted circular badge that carries a screen's leading icon.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.size = 44,
    this.iconSize = 20,
    this.color,
    this.background,
  });
  final IconData icon;
  final double size, iconSize;
  final Color? color, background;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: background ?? scheme.primaryContainer,
        ),
        child: Icon(
          icon,
          size: iconSize,
          color: color ?? scheme.onPrimaryContainer,
        ),
      ),
    );
  }
}

/// Small uppercase-feel section heading with a leading icon.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.icon});
  final String title;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
        ],
        Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
      ],
    );
  }
}

/// Quiet status pill: coloured dot plus label, used for freshness and
/// similar at-a-glance state. Colour never carries meaning alone — the
/// label text is always present.
class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GoldValueSwitch(
      child: Container(
        key: ValueKey('pill-$label'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            ),
            const SizedBox(width: 6),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}

/// Empty state with guidance and an optional call to action, instead of a
/// bare line of text.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.action,
    this.textKey,
  });
  final IconData icon;
  final String message;
  final Widget? action;
  final ValueKey<String>? textKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GoldEntrance(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconBadge(icon: icon, size: 72, iconSize: 32),
            const SizedBox(height: 16),
            Text(
              message,
              key: textKey,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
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
