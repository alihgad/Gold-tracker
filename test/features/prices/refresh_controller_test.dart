import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/core/database.dart';
import 'package:gold_tracker/features/prices/application/refresh_controller.dart';
import 'package:gold_tracker/features/prices/data/quote_repository.dart';
import 'package:gold_tracker/features/prices/domain/quote_set.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('simultaneous refresh triggers share one active selection', () async {
    sqfliteFfiInit();
    final repository = _SlowRepository();
    final container = ProviderContainer(
      overrides: [quoteRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    await container.read(quotesProvider.future);
    expect(repository.calls, 1);
    final controller = container.read(quotesProvider.notifier);
    final first = controller.refresh();
    final second = controller.refresh();
    expect(repository.calls, 2);
    repository.pending.complete(null);
    await Future.wait([first, second]);
    expect(repository.calls, 2);
  });
}

class _SlowRepository extends QuoteRepository {
  _SlowRepository()
    : super(GoldDatabase(factory: databaseFactoryFfi), allowed: const {});

  int calls = 0;
  final Completer<QuoteSet?> pending = Completer<QuoteSet?>();

  @override
  Future<QuoteSet?> select(int nowMs) {
    calls++;
    if (calls == 1) return Future.value(null);
    return pending.future;
  }
}
