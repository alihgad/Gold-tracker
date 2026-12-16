import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';

import '../../../app/motion.dart';
import '../../../app/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../application/ledger_controller.dart';
import '../domain/replay.dart';
import '../../settings/application/preferences.dart';
import 'trade_ui.dart';

class TransactionDetailPage extends ConsumerWidget {
  const TransactionDetailPage({super.key, required this.transactionId});
  final String transactionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ledgerState = ref.watch(ledgerProvider);
    final id = int.tryParse(transactionId);
    if (ledgerState.isLoading) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: CircularProgressIndicator(semanticsLabel: t.loading),
        ),
      );
    }
    if (ledgerState.hasError) {
      return Scaffold(
        appBar: AppBar(title: Text(t.details)),
        body: Center(child: Text(t.failed)),
      );
    }
    final ledger = ledgerState.requireValue;
    final record = id == null
        ? null
        : ledger.records.where((r) => r.trade.id == id).firstOrNull;
    if (record == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t.missingRecord)));
        context.go('/transactions');
      });
      return Scaffold(
        appBar: AppBar(title: Text(t.details)),
        body: Center(child: Text(t.missingRecord)),
      );
    }
    final trade = record.trade;
    final proposal = Mutation.edit(trade.id, (
      timeMs: trade.timeMs,
      kind: trade.kind,
      karat: trade.karat,
      mg: trade.mg,
      input: trade.input,
      mode: trade.mode,
    ));
    final effect = preview(
      ledger.records.map((r) => r.trade).toList(),
      proposal,
      ref.read(clockProvider)(),
      baseRevision: ledger.revision,
    ).effect!;
    final hidden =
        ref.watch(preferencesProvider).asData?.value.hideBalances ?? true;
    if (hidden) {
      return Scaffold(
        appBar: AppBar(title: Text(t.details)),
        body: Center(
          child: GoldEntrance(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const IconBadge(
                  icon: LucideIcons.eyeOff,
                  size: 72,
                  iconSize: 32,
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
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(t.failed)));
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(t.details),
        actions: [
          IconButton(
            tooltip: t.edit,
            onPressed: () => context.push('/trade/${trade.id}/edit'),
            icon: const Icon(LucideIcons.pencil),
          ),
          IconButton(
            tooltip: t.delete,
            onPressed: () =>
                _delete(context, ref, ledger.revision, trade.id, t),
            icon: Icon(
              LucideIcons.trash2,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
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
                              .withValues(alpha: 0.16),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Stack(
                      children: [
                        PositionedDirectional(
                          top: -20,
                          end: -12,
                          child: ExcludeSemantics(
                            child: Icon(
                              trade.kind == Kind.buy
                                  ? LucideIcons.arrowDownToLine
                                  : LucideIcons.arrowUpFromLine,
                              size: 88,
                              color: Theme.of(context).colorScheme.primary
                                  .withValues(alpha: 0.16),
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                IconBadge(
                                  icon: trade.kind == Kind.buy
                                      ? LucideIcons.arrowDownToLine
                                      : LucideIcons.arrowUpFromLine,
                                  background: Theme.of(context)
                                      .colorScheme
                                      .surface
                                      .withValues(alpha: 0.6),
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onPrimaryContainer,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${t.kindLabel(trade.kind)} ${t.karatLabel(trade.karat)}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge,
                                      ),
                                      Text(
                                        t.instant(trade.timeMs),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Metric(
                              t.total,
                              t.money(effect.total),
                              emphasis: true,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                InfoCard(
                  delay: const Duration(milliseconds: 80),
                  children: [
                    Metric(t.weight, t.mass(trade.mg)),
                    Metric(t.modeLabel(trade.mode), t.money(trade.input)),
                    if (trade.kind == Kind.sell) ...[
                      Metric(t.allocation, t.money(effect.allocatedCost)),
                      Metric(
                        t.realized,
                        t.money(effect.saleDelta, signed: true),
                      ),
                    ],
                    if (record.note != null) ...[
                      const Divider(height: 24),
                      Text(
                        t.note,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(record.note!),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    int revision,
    int id,
    AppLocalizations t,
  ) async {
    if (!await confirmTrade(context, t.confirmDelete, t.delete) ||
        !context.mounted) {
      return;
    }
    try {
      await ref
          .read(ledgerProvider.notifier)
          .apply(Mutation.remove(id), expectedRevision: revision);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t.saved)));
        context.go('/transactions');
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t.tradeError(error))));
      }
    }
  }
}
