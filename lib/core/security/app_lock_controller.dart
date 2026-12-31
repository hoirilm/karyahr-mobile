import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/app_preferences.dart';
import 'biometric_gate.dart';

class AppLockState {
  const AppLockState({
    this.enabled = false,
    this.isLocked = false,
    this.isAuthenticating = false,
    this.hasLoaded = false,
  });

  final bool enabled;
  final bool isLocked;
  final bool isAuthenticating;
  final bool hasLoaded;

  AppLockState copyWith({
    bool? enabled,
    bool? isLocked,
    bool? isAuthenticating,
    bool? hasLoaded,
  }) {
    return AppLockState(
      enabled: enabled ?? this.enabled,
      isLocked: isLocked ?? this.isLocked,
      isAuthenticating: isAuthenticating ?? this.isAuthenticating,
      hasLoaded: hasLoaded ?? this.hasLoaded,
    );
  }
}

enum AppLockToggleResult {
  updated,
  cancelled,
  unavailable,
}

final appLockControllerProvider =
    NotifierProvider<AppLockController, AppLockState>(AppLockController.new);

/// Mengelola Kunci Aplikasi opsional berbasis biometrik/PIN perangkat.
/// Sesi token server tetap aktif, tetapi layar aplikasi dilindungi setelah
/// cold start atau kembali dari background lebih dari 30 detik.
class AppLockController extends Notifier<AppLockState> {
  static const Duration idleThreshold = Duration(seconds: 30);

  bool _loadedOnce = false;
  DateTime? _backgroundedAtUtc;

  @override
  AppLockState build() {
    if (!_loadedOnce) {
      _loadedOnce = true;
      Future.microtask(_load);
    }
    return const AppLockState();
  }

  Future<void> _load() async {
    final enabled = await ref.read(appPreferencesProvider).readAppLockEnabled();
    state = state.copyWith(
      enabled: enabled,
      isLocked: enabled,
      hasLoaded: true,
    );
  }

  void markBackgrounded() {
    if (!state.enabled) return;
    _backgroundedAtUtc = DateTime.now().toUtc();
  }

  void handleResumed({required bool isAuthenticated}) {
    final bgAt = _backgroundedAtUtc;
    _backgroundedAtUtc = null;
    if (!state.enabled || !isAuthenticated || bgAt == null) return;
    if (DateTime.now().toUtc().difference(bgAt) >= idleThreshold) {
      state = state.copyWith(isLocked: true);
      Future.microtask(unlock);
    }
  }

  void clearLockState() {
    _backgroundedAtUtc = null;
    if (state.isLocked || state.isAuthenticating) {
      state = state.copyWith(isLocked: false, isAuthenticating: false);
    }
  }

  Future<BiometricAuthStatus> unlock() async {
    if (state.isAuthenticating) return BiometricAuthStatus.cancelled;
    state = state.copyWith(isAuthenticating: true);
    try {
      final result = await ref.read(biometricGateProvider).authenticate(
            reason: 'Verifikasi identitas untuk membuka KaryaHR.',
          );
      if (result == BiometricAuthStatus.authenticated) {
        state = state.copyWith(isLocked: false, isAuthenticating: false);
      } else {
        state = state.copyWith(isAuthenticating: false);
      }
      return result;
    } catch (_) {
      state = state.copyWith(isAuthenticating: false);
      return BiometricAuthStatus.unavailable;
    }
  }

  Future<AppLockToggleResult> setEnabled(bool nextValue) async {
    if (nextValue == state.enabled) return AppLockToggleResult.updated;

    final result = await ref.read(biometricGateProvider).authenticate(
          reason: nextValue
              ? 'Verifikasi untuk mengaktifkan Kunci Aplikasi KaryaHR.'
              : 'Verifikasi untuk menonaktifkan Kunci Aplikasi KaryaHR.',
        );

    if (result == BiometricAuthStatus.unavailable) {
      return AppLockToggleResult.unavailable;
    }
    if (result != BiometricAuthStatus.authenticated) {
      return AppLockToggleResult.cancelled;
    }

    await ref.read(appPreferencesProvider).writeAppLockEnabled(nextValue);
    state = state.copyWith(
      enabled: nextValue,
      isLocked: false,
      hasLoaded: true,
    );
    return AppLockToggleResult.updated;
  }
}
