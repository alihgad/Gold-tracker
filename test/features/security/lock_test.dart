import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/features/security/application/lock_controller.dart';
import 'package:gold_tracker/features/security/presentation/unlock.dart';
import 'package:gold_tracker/l10n/app_localizations.dart';

class FakeAccess implements DeviceAccess {
  bool enabled = true, broken = false;
  int count = 0;
  Completer<bool> pending = Completer();
  @override
  Future<bool> read() async {
    if (broken) throw StateError('policy');
    return enabled;
  }

  @override
  Future<void> write(bool enabled) async {
    this.enabled = enabled;
  }

  @override
  Future<bool> authenticate(String reason) {
    count++;
    return pending.future;
  }
}

void main() {
  test(
    'enable and disable require a challenge, cancellation does not persist',
    () async {
      final device = FakeAccess()..enabled = false;
      final c = ProviderContainer(
        overrides: [accessProvider.overrideWithValue(device)],
      );
      addTearDown(c.dispose);
      await c.read(lockProvider.future);
      final lock = c.read(lockProvider.notifier);
      for (final (next, ok, expected) in [
        (true, false, false),
        (true, true, true),
        (false, false, true),
        (false, true, false),
      ]) {
        device.pending = Completer();
        final result = lock.configure(next, 'test');
        expect(await lock.configure(next, 'test'), isFalse);
        device.pending.complete(ok);
        expect(await result, ok);
        expect(device.enabled, expected);
      }
    },
  );
  for (final failed in [false, true]) {
    testWidgets(
      'guard first frame, canceled prompt, retry, background and resume. storage failure=$failed',
      (tester) async {
        final device = FakeAccess()..broken = failed;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [accessProvider.overrideWithValue(device)],
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: PrivacyGate(child: Text('private')),
            ),
          ),
        );
        expect(find.text('private'), findsNothing);
        await tester.pump();
        await tester.pump();
        if (failed) {
          expect(find.text('Could not read the lock settings'), findsOneWidget);
          expect(device.count, 0);
          device.broken = false;
          await tester.tap(find.text('Retry'));
          await tester.pump();
          await tester.pump();
        }
        expect(device.count, 1);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(device.count, 1);
        device.pending.complete(false);
        await tester.pumpAndSettle();
        expect(find.text('private'), findsNothing);
        device.pending = Completer();
        await tester.tap(find.text('Retry'));
        device.pending.complete(true);
        await tester.pumpAndSettle();
        expect(find.text('private'), findsOneWidget);
        device.pending = Completer();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(find.text('private'), findsNothing);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(find.text('private'), findsNothing);
        expect(device.count, 3);
        device.pending.complete(true);
        await tester.pumpAndSettle();
        expect(find.text('private'), findsOneWidget);
      },
    );
  }
}
