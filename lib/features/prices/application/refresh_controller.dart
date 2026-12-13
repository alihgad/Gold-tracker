import 'package:flutter/widgets.dart';

import '../data/feed.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ledger/application/ledger_controller.dart';
import '../data/price_diagnostics.dart';
import '../data/quote_repository.dart';
import '../domain/quote_set.dart';

final priceDiagnosticsProvider = Provider<PriceDiagnostics>(
  (ref) => const PriceDiagnostics(),
);
final quoteRepositoryProvider = Provider<QuoteRepository>(
  (ref) => QuoteRepository(ref.watch(databaseProvider)),
);
final quotesProvider = AsyncNotifierProvider<QuotesController, QuoteSet?>(
  QuotesController.new,
  retry: (_, _) => null,
);
final dealerBuysProvider = Provider<Map<int, int>>(
  (ref) =>
      ref.watch(quotesProvider).asData?.value?.dealerBuys ?? const <int, int>{},
);

final class QuotesController extends AsyncNotifier<QuoteSet?> {
  Future<void>? _active;

  bool _foreground = true;
  RefreshCycle? _cycle;
  QuoteFailure? failure;
  @override
  Future<QuoteSet?> build() async {
    final clock = ref.watch(clockProvider);
    final repo = ref.watch(quoteRepositoryProvider);
    final diagnostics = ref.watch(priceDiagnosticsProvider);
    if (repo.allowed.isNotEmpty) {
      final feed = PublicFeed(clock);
      _cycle = RefreshCycle(feed.fetch, clock, diagnostics: diagnostics);
      Timer? poll;
      void schedule() {
        poll?.cancel();
        poll = Timer.periodic(
          const Duration(minutes: 5),
          (_) => unawaited(refresh()),
        );
      }

      final lifecycle = AppLifecycleListener(
        onStateChange: (state) {
          _foreground = state == AppLifecycleState.resumed;
          if (_foreground) {
            schedule();
            unawaited(refresh());
          } else {
            poll?.cancel();
          }
        },
      );
      ref.onDispose(() {
        poll?.cancel();
        lifecycle.dispose();
        feed.dispose();
      });
      schedule();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (ref.mounted) unawaited(refresh());
      });
    } else {
      diagnostics.record(
        'prices.refresh_skipped reason=providers_disabled approvedCount=0',
      );
    }
    final selected = await repo.select(clock());
    diagnostics.quoteSet('view_state', selected, evaluatedAtMs: clock());
    return selected;
  }

  Future<void> refresh() =>
      _active ??= _refresh().whenComplete(() => _active = null);

  Future<void> _refresh() async {
    if (!ref.mounted || !_foreground) return;
    final repo = ref.read(quoteRepositoryProvider);
    final clock = ref.read(clockProvider);
    final diagnostics = ref.read(priceDiagnosticsProvider);
    final previous = state.asData?.value;
    bool active() => ref.mounted && _foreground;
    try {
      final cycle = _cycle;
      if (cycle != null) {
        failure = await cycle.run(
          repo.allowed,
          (batch) => repo.store(batch, active: active),
          active,
        );
      }
      if (!active()) return;
      final latest = await repo.select(clock());
      if (active()) {
        diagnostics.quoteSet('view_state', latest, evaluatedAtMs: clock());
        state = AsyncData(latest);
      }
    } catch (_) {
      failure = QuoteFailure.storage;
      diagnostics.record('prices.refresh_failed failure=storage');
      if (active()) state = AsyncData(previous);
    }
  }
}
