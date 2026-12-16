import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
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
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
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
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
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
                  const SizedBox(height: 16),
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
                    InfoCard(
                      children: [
                        Column(
                          children: [
                            for (var i = 0; i < filtered.length; i++) ...[
                              if (i > 0) const Divider(height: 1, indent: 68),
                              ListTile(
                                key: ValueKey(
                                  'transaction-${filtered[i].trade.id}',
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                leading: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: filtered[i].trade.kind == Kind.buy
                                        ? Theme.of(context)
                                              .colorScheme
                                              .secondaryContainer
                                        : Theme.of(context)
                                              .colorScheme
                                              .tertiaryContainer,
                                  ),
                                  child: Icon(
                                    filtered[i].trade.kind == Kind.buy
                                        ? LucideIcons.arrowDown
                                        : LucideIcons.arrowUp,
                                    size: 20,
                                    color: filtered[i].trade.kind == Kind.buy
                                        ? Theme.of(context)
                                              .colorScheme
                                              .onSecondaryContainer
                                        : Theme.of(context)
                                              .colorScheme
                                              .onTertiaryContainer,
                                  ),
                                ),
                                title: Text(
                                  '${t.kindLabel(filtered[i].trade.kind)} ${t.karatLabel(filtered[i].trade.karat)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AmountText(t.mass(filtered[i].trade.mg)),
                                    Text(t.instant(filtered[i].trade.timeMs)),
                                  ],
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    AmountText(
                                      t.money(filtered[i].trade.total),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                  ],
                                ),
                                onTap: () => context.push(
                                  '/transactions/${filtered[i].trade.id}',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
