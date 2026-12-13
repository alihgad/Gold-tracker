import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database.dart';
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

  @override
  Future<QuoteSet?> build() async {
    final now = ref.watch(clockProvider)();
    return ref.watch(quoteRepositoryProvider).select(now);
  }

  /// Coalesces refresh triggers. There are intentionally no production source
  /// requests until a provider has passed its documented rights and direction gates.
  Future<void> refresh() =>
      _active ??= _refresh().whenComplete(() => _active = null);

  Future<void> _refresh() async {
    if (!ref.mounted) return;
    state = const AsyncLoading<QuoteSet?>().copyWithPrevious(state);
    try {
      state = AsyncData(
        await ref
            .read(quoteRepositoryProvider)
            .select(ref.read(clockProvider)()),
      );
    } catch (_) {
      if (ref.mounted)
        state = AsyncError(
          QuoteFailure.storage,
          StackTrace.current,
        ).copyWithPrevious(state);
    }
  }
}
