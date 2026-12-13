import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../application/ledger_controller.dart';
import '../data/trade_repository.dart';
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
    if (ledgerState.isLoading)
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: CircularProgressIndicator(semanticsLabel: t.loading),
        ),
      );
    if (ledgerState.hasError)
      return Scaffold(
        appBar: AppBar(title: Text(t.details)),
        body: Center(child: Text(t.failed)),
      );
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
    if (hidden)
      return Scaffold(
        appBar: AppBar(title: Text(t.details)),
        body: Center(
          child: FilledButton.icon(
            icon: const Icon(Icons.visibility_outlined),
            label: Text(t.show),
            onPressed: () async {
              try {
                await ref
                    .read(preferencesProvider.notifier)
                    .setHideBalances(false);
              } catch (_) {
                if (context.mounted)
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(t.failed)));
              }
            },
          ),
        ),
      );
    return Scaffold(
      appBar: AppBar(
        title: Text(t.details),
        actions: [
          IconButton(
            tooltip: t.edit,
            onPressed: () => context.push('/trade/${trade.id}/edit'),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: t.delete,
            onPressed: () =>
                _delete(context, ref, ledger.revision, trade.id, t),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            InfoCard(
              children: [
                Metric(t.type, t.kindLabel(trade.kind)),
                Metric(t.karat, t.karatLabel(trade.karat)),
                Metric(t.weight, t.mass(trade.mg)),
                Metric(
                  t.modeLabel(trade.mode),
                  trade.mode == InputMode.total
                      ? t.money(trade.input)
                      : t.money(trade.input),
                ),
                Metric(t.total, t.money(effect.total), emphasis: true),
                Metric(t.dateTime, t.instant(trade.timeMs)),
                if (trade.kind == Kind.sell) ...[
                  Metric(t.allocation, t.money(effect.allocatedCost)),
                  Metric(t.realized, t.money(effect.saleDelta, signed: true)),
                ],
                if (record.note != null) Metric(t.note, record.note!),
              ],
            ),
          ],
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
        !context.mounted)
      return;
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
      if (context.mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t.tradeError(error))));
    }
  }
}
