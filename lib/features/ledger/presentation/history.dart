import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';

import '../../../app/motion.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/amount_text.dart';
import '../application/ledger_controller.dart';
import '../data/trade_record.dart';
import '../data/trade_repository.dart';
import '../domain/replay.dart';
import 'trade_ui.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  Kind? _kind;
  int? _karat;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ledgerState = ref.watch(ledgerProvider);
    return ledgerState.when(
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
        final filtered =
            ledger.records
                .where(
                  (record) =>
                      (_kind == null || record.trade.kind == _kind) &&
                      (_karat == null || record.trade.karat == _karat),
                )
                .toList()
              ..sort((a, b) => Trade.compare(b.trade, a.trade));
        final scheme = Theme.of(context).colorScheme;
        return SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  GoldEntrance(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final kind in [null, ...Kind.values])
                                  ChoiceChip(
                                    key: ValueKey(
                                      'filter-kind-${kind?.name ?? 'all'}',
                                    ),
                                    label: Text(
                                      kind == null ? t.all : t.kindLabel(kind),
                                    ),
                                    selected: _kind == kind,
                                    onSelected: (_) =>
                                        setState(() => _kind = kind),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final karat in [null, ...karats])
                                  ChoiceChip(
                                    key: ValueKey(
                                      'filter-karat-${karat ?? 'all'}',
                                    ),
                                    label: Text(
                                      karat == null
                                          ? '${t.karat}: ${t.all}'
                                          : t.karatLabel(karat),
                                    ),
                                    selected: _karat == karat,
                                    onSelected: (_) =>
                                        setState(() => _karat = karat),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _historyBody(t, ledger, filtered, scheme),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _historyBody(
    AppLocalizations t,
    LedgerSnapshot ledger,
    List<TradeRecord> filtered,
    ColorScheme scheme,
  ) {
    if (filtered.isEmpty &&
        ledger.records.isNotEmpty &&
        (_kind != null || _karat != null)) {
      return EmptyState(
        icon: LucideIcons.searchX,
        message: t.noResults,
        action: TextButton(
          onPressed: () => setState(() {
            _kind = null;
            _karat = null;
          }),
          child: Text(t.clearFilters),
        ),
      );
    }
    if (filtered.isEmpty) {
      return EmptyState(
        icon: LucideIcons.receiptText,
        message: t.empty,
        action: FilledButton.icon(
          key: const ValueKey('new-buy'),
          onPressed: () => context.push('/trade/new'),
          icon: const Icon(LucideIcons.plus),
          label: Text(t.buy),
        ),
      );
    }
    final records = filtered;
    return Column(
      children: [
        for (var i = 0; i < records.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GoldEntrance(
              delay: Duration(milliseconds: 50 * i.clamp(0, 6)),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  key: ValueKey('transaction-${records[i].trade.id}'),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: records[i].trade.kind == Kind.buy
                          ? scheme.secondaryContainer
                          : scheme.tertiaryContainer,
                    ),
                    child: Icon(
                      records[i].trade.kind == Kind.buy
                          ? LucideIcons.arrowDownToLine
                          : LucideIcons.arrowUpFromLine,
                      size: 21,
                      color: records[i].trade.kind == Kind.buy
                          ? scheme.onSecondaryContainer
                          : scheme.onTertiaryContainer,
                    ),
                  ),
                  title: Text(
                    '${t.kindLabel(records[i].trade.kind)} ${t.karatLabel(records[i].trade.karat)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AmountText(t.mass(records[i].trade.mg)),
                      Text(t.instant(records[i].trade.timeMs)),
                    ],
                  ),
                  trailing: AmountText(
                    t.money(records[i].trade.total),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  onTap: () =>
                      context.push('/transactions/${records[i].trade.id}'),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
