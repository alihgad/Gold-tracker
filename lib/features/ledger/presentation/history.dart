import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/amount_text.dart';
import '../application/ledger_controller.dart';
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
        final filtered =
            ledger.records
                .where(
                  (record) =>
                      (_kind == null || record.trade.kind == _kind) &&
                      (_karat == null || record.trade.karat == _karat),
                )
                .toList()
              ..sort((a, b) => Trade.compare(b.trade, a.trade));
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final kind in [null, ...Kind.values])
                    ChoiceChip(
                      key: ValueKey('filter-kind-${kind?.name ?? 'all'}'),
                      label: Text(kind == null ? t.all : t.kindLabel(kind)),
                      selected: _kind == kind,
                      onSelected: (_) => setState(() => _kind = kind),
                    ),
                  for (final karat in [null, ...karats])
                    ChoiceChip(
                      key: ValueKey('filter-karat-${karat ?? 'all'}'),
                      label: Text(
                        karat == null
                            ? '${t.karat}: ${t.all}'
                            : t.karatLabel(karat),
                      ),
                      selected: _karat == karat,
                      onSelected: (_) => setState(() => _karat = karat),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty &&
                  ledger.records.isNotEmpty &&
                  (_kind != null || _karat != null))
                Column(
                  children: [
                    Text(t.noResults),
                    TextButton(
                      onPressed: () => setState(() {
                        _kind = null;
                        _karat = null;
                      }),
                      child: Text(t.clearFilters),
                    ),
                  ],
                )
              else if (filtered.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(t.empty),
                  ),
                )
              else
                for (final record in filtered)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      key: ValueKey('transaction-${record.trade.id}'),
                      title: Text(
                        '${t.kindLabel(record.trade.kind)} · ${t.karatLabel(record.trade.karat)}',
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AmountText(t.mass(record.trade.mg)),
                          Text(t.instant(record.trade.timeMs)),
                        ],
                      ),
                      trailing: AmountText(t.money(record.trade.total)),
                      onTap: () =>
                          context.push('/transactions/${record.trade.id}'),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}
