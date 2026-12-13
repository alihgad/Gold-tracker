import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

abstract interface class DeviceAccess {
  Future<bool> read();
  Future<void> write(bool enabled);
  Future<bool> authenticate(String reason);
}

class NativeAccess implements DeviceAccess {
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );
  final _auth = LocalAuthentication();
  static const _key = 'gold.deviceLock.v1';
  @override
  Future<bool> read() async => switch (await _storage.read(key: _key)) {
    null || 'off' => false,
    'on' => true,
    _ => throw const FormatException(),
  };
  @override
  Future<void> write(bool enabled) =>
      _storage.write(key: _key, value: enabled ? 'on' : 'off');
  @override
  Future<bool> authenticate(String reason) async =>
      await _auth.isDeviceSupported() &&
      await _auth.authenticate(localizedReason: reason);
}

final accessProvider = Provider<DeviceAccess>((ref) => NativeAccess());
final lockProvider = AsyncNotifierProvider<LockController, LockState>(
  LockController.new,
  retry: (_, _) => null,
);
typedef LockState = ({bool enabled, bool locked, bool busy, bool failed});

class LockController extends AsyncNotifier<LockState> {
  @override
  Future<LockState> build() async {
    final enabled = await ref.watch(accessProvider).read();
    return (enabled: enabled, locked: enabled, busy: false, failed: false);
  }

  void background() {
    final current = state.asData?.value;
    if (current != null && current.enabled && !current.busy) {
      state = const AsyncData((
        enabled: true,
        locked: true,
        busy: false,
        failed: false,
      ));
    }
  }

  Future<bool> authorize(String reason) async {
    final current = state.asData?.value;
    if (current == null || current.busy) return false;
    if (!current.enabled) return true;
    return _challenge(reason);
  }

  Future<bool> configure(bool enable, String reason) =>
      _challenge(reason, enable: enable);
  Future<bool> _challenge(String reason, {bool? enable}) async {
    final current = state.asData?.value;
    if (current == null || current.busy || (current.locked && enable != null)) {
      return false;
    }
    final service = ref.read(accessProvider);
    state = AsyncData((
      enabled: current.enabled,
      locked: current.locked,
      busy: true,
      failed: false,
    ));
    bool ok = false;
    try {
      ok = await service.authenticate(reason);
    } catch (_) {
      ok = false;
    }
    if (!ref.mounted) return false;
    if (ok && enable != null) {
      try {
        await service.write(enable);
      } catch (error, stack) {
        if (ref.mounted) state = AsyncError(error, stack);
        return false;
      }
    }
    if (!ref.mounted) return false;
    state = AsyncData((
      enabled: ok ? (enable ?? current.enabled) : current.enabled,
      locked: !ok && current.locked,
      busy: false,
      failed: !ok,
    ));
    return ok;
  }
}
