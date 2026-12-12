import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/database.dart';
import '../data/trade_repository.dart';
import '../domain/replay.dart';

final clockProvider = Provider<int Function()>(
  (ref) =>
      () => DateTime.now().millisecondsSinceEpoch,
);

final databaseProvider = Provider<GoldDatabase>((ref) {
  final database = GoldDatabase(factory: databaseFactory);
  ref.onDispose(() => unawaited(database.close()));
  return database;
});

final tradeRepositoryProvider = Provider<TradeRepository>(
  (ref) => TradeRepository(
    ref.watch(databaseProvider),
    nowMs: ref.watch(clockProvider),
  ),
);

final ledgerProvider = AsyncNotifierProvider<LedgerController, LedgerSnapshot>(
  LedgerController.new,
  retry: (_, _) => null,
);

final portfolioProvider = Provider<AsyncValue<Summary>>(
  (ref) => ref
      .watch(ledgerProvider)
      .whenData((ledger) => value(ledger.positions, const {})),
);

final class LedgerController extends AsyncNotifier<LedgerSnapshot> {
  @override
  Future<LedgerSnapshot> build() => ref.watch(tradeRepositoryProvider).load();

  Future<LedgerSnapshot> apply(
    Mutation change, {
    required int expectedRevision,
  }) async {
    final committed = await ref
        .read(tradeRepositoryProvider)
        .apply(change, expectedRevision: expectedRevision);
    if (ref.mounted &&
        (state.asData?.value.revision ?? -1) < committed.revision) {
      state = AsyncData(committed);
    }
    return committed;
  }

  void retry() => ref.invalidateSelf();
}
