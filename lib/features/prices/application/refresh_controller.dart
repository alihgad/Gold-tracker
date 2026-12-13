import 'package:flutter/widgets.dart';

import '../data/feed.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ledger/application/ledger_controller.dart';
import '../data/quote_repository.dart';
import '../domain/quote_set.dart';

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
    if (repo.allowed.isNotEmpty) {
      final feed = PublicFeed(clock);
      _cycle = RefreshCycle(feed.fetch, clock);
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
    }
    return repo.select(clock());
  }

  Future<void> refresh() =>
      _active ??= _refresh().whenComplete(() => _active = null);

  Future<void> _refresh() async {
    if (!ref.mounted || !_foreground) return;
    final repo = ref.read(quoteRepositoryProvider);
    final clock = ref.read(clockProvider);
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
      if (active()) state = AsyncData(latest);
    } catch (_) {
      failure = QuoteFailure.storage;
      if (active()) state = AsyncData(previous);
    }
  }
}
