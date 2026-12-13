import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/features/security/application/lock_controller.dart';
import 'package:gold_tracker/features/security/presentation/unlock.dart';
import 'package:gold_tracker/l10n/app_localizations.dart';

class FakeAccess implements DeviceAccess {
  bool enabled = true, broken = false;
  bool failWrite = false;
  int count = 0;
  Completer<bool> pending = Completer();
  Completer<bool>? readPending;
  @override
  Future<bool> read() async {
    if (broken) throw StateError('policy');
    if (readPending case final pending?) return pending.future;
    return enabled;
  }

  @override
  Future<void> write(bool enabled) async {
    if (failWrite) throw StateError('storage');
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
        final countBefore = device.count;
        final result = lock.configure(next, 'test');
        expect(await lock.configure(next, 'test'), isFalse);
        device.pending.complete(ok);
        expect(await result, ok);
        expect(device.enabled, expected);
        expect(device.count, countBefore + 1);
      }
    },
  );

  test(
    'failed policy write does not enable lock and can recover by rereading',
    () async {
      final device = FakeAccess()
        ..enabled = false
        ..failWrite = true;
      final container = ProviderContainer(
        overrides: [accessProvider.overrideWithValue(device)],
      );
      addTearDown(container.dispose);
      await container.read(lockProvider.future);
      final pending = container
          .read(lockProvider.notifier)
          .configure(true, 'test');
      device.pending.complete(true);
      expect(await pending, isFalse);
      expect(device.enabled, isFalse);
      expect(container.read(lockProvider).hasError, isTrue);
      device.failWrite = false;
      container.invalidate(lockProvider);
      expect((await container.read(lockProvider.future)).enabled, isFalse);
    },
  );

  testWidgets(
    'slow policy read keeps private content hidden until it resolves',
    (tester) async {
      final device = FakeAccess()..readPending = Completer<bool>();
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
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text('private'), findsNothing);
      device.readPending!.complete(true);
      await tester.pump();
      await tester.pump();
      expect(device.count, 1);
      device.pending.complete(false);
      await tester.pumpAndSettle();
      expect(find.text('private'), findsNothing);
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
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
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
        device.pending = Completer();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        expect(find.text('private'), findsNothing);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(device.count, 4);
        expect(find.text('private'), findsNothing);
        device.pending.complete(true);
        await tester.pumpAndSettle();
        expect(find.text('private'), findsOneWidget);
      },
    );
  }
}
