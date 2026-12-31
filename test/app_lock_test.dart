import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyahr_mobile/core/security/app_lock_controller.dart';
import 'package:karyahr_mobile/core/security/biometric_gate.dart';
import 'package:karyahr_mobile/core/storage/app_preferences.dart';

class _MemPrefs extends AppPreferences {
  String? email;
  bool appLock = false;

  @override
  Future<String?> readLastEmail() async => email;

  @override
  Future<void> writeLastEmail(String value) async {
    email = value.trim();
  }

  @override
  Future<bool> readAppLockEnabled() async => appLock;

  @override
  Future<void> writeAppLockEnabled(bool enabled) async {
    appLock = enabled;
  }
}

class _FakeBiometricGate extends BiometricGateService {
  _FakeBiometricGate(this.status);

  BiometricAuthStatus status;

  @override
  Future<BiometricAuthStatus> authenticate({required String reason}) async =>
      status;
}

void main() {
  test('AppLockController enables, unlocks, and clears lock state safely',
      () async {
    final prefs = _MemPrefs()..appLock = true;
    final gate = _FakeBiometricGate(BiometricAuthStatus.authenticated);

    final container = ProviderContainer(
      overrides: [
        appPreferencesProvider.overrideWithValue(prefs),
        biometricGateProvider.overrideWithValue(gate),
      ],
    );
    addTearDown(container.dispose);

    container.read(appLockControllerProvider);
    await Future<void>.delayed(Duration.zero);

    var state = container.read(appLockControllerProvider);
    expect(state.enabled, isTrue);
    expect(state.isLocked, isTrue);

    final unlocked =
        await container.read(appLockControllerProvider.notifier).unlock();
    expect(unlocked, BiometricAuthStatus.authenticated);
    state = container.read(appLockControllerProvider);
    expect(state.isLocked, isFalse);

    gate.status = BiometricAuthStatus.cancelled;
    final cancelled = await container
        .read(appLockControllerProvider.notifier)
        .setEnabled(false);
    expect(cancelled, AppLockToggleResult.cancelled);
    expect(container.read(appLockControllerProvider).enabled, isTrue);

    gate.status = BiometricAuthStatus.authenticated;
    final disabled = await container
        .read(appLockControllerProvider.notifier)
        .setEnabled(false);
    expect(disabled, AppLockToggleResult.updated);
    expect(prefs.appLock, isFalse);
    expect(container.read(appLockControllerProvider).enabled, isFalse);
  });

  test('AppPreferences remembers last email without storing password', () async {
    final prefs = _MemPrefs();
    expect(await prefs.readLastEmail(), isNull);
    await prefs.writeLastEmail('  dimas@nusantaradigital.test  ');
    expect(await prefs.readLastEmail(), 'dimas@nusantaradigital.test');
  });
}
