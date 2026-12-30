import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

enum BiometricAuthStatus {
  authenticated,
  cancelled,
  unavailable,
}

final biometricGateProvider = Provider<BiometricGateService>((ref) {
  return BiometricGateService();
});

/// Layanan autentikasi biometrik / kunci layar perangkat (sidik jari, wajah,
/// atau PIN/pola) untuk melindungi data sensitif seperti nominal slip gaji.
class BiometricGateService {
  BiometricGateService({LocalAuthentication? localAuth})
      : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;

  Future<BiometricAuthStatus> authenticate({
    required String reason,
  }) async {
    try {
      final isSupported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      if (!isSupported && !canCheck) {
        return BiometricAuthStatus.unavailable;
      }

      final didAuth = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
        sensitiveTransaction: true,
      );
      return didAuth
          ? BiometricAuthStatus.authenticated
          : BiometricAuthStatus.cancelled;
    } on LocalAuthException catch (e) {
      return switch (e.code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.timeout ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.authInProgress =>
          BiometricAuthStatus.cancelled,
        _ => BiometricAuthStatus.unavailable,
      };
    } on PlatformException {
      return BiometricAuthStatus.unavailable;
    } on MissingPluginException {
      return BiometricAuthStatus.unavailable;
    } catch (_) {
      return BiometricAuthStatus.unavailable;
    }
  }
}
