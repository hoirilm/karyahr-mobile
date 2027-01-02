import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/device_info_helper.dart';
import '../../data/auth_repository.dart';
import '../../data/models/auth_models.dart';

enum AuthStatus {
  /// Memeriksa token tersimpan & memvalidasi sesi ke `GET /auth/me`.
  unknown,

  /// Tidak ada sesi aktif (harus menampilkan halaman Login).
  unauthenticated,

  /// Pengguna terautentikasi dengan profil valid dari server.
  authenticated,
}

class AuthState {
  const AuthState({
    required this.status,
    this.user,
    this.sessionNotice,
    this.restoreError,
  });

  const AuthState.unknown({this.restoreError})
      : status = AuthStatus.unknown,
        user = null,
        sessionNotice = null;

  const AuthState.unauthenticated({this.sessionNotice})
      : status = AuthStatus.unauthenticated,
        user = null,
        restoreError = null;

  const AuthState.authenticated(AuthUser this.user)
      : status = AuthStatus.authenticated,
        sessionNotice = null,
        restoreError = null;

  final AuthStatus status;
  final AuthUser? user;

  /// Pesan sekali tampil di layar Login (mis. sesi kedaluwarsa / akun nonaktif).
  final String? sessionNotice;

  /// Pesan error jaringan saat restore sesi, agar user bisa retry tanpa
  /// kehilangan token tersimpan.
  final String? restoreError;

  bool get isAuthenticated => status == AuthStatus.authenticated && user != null;
}

/// Provider nama perangkat agar mudah di-override pada pengujian.
final deviceNameProvider = Provider<Future<String> Function()>(
  (ref) => DeviceInfoHelper.getDeviceName,
);

/// Pengelola state autentikasi global berbasis Riverpod [Notifier].
class AuthController extends Notifier<AuthState> {
  bool _startedRestore = false;

  @override
  AuthState build() {
    final bus = ref.watch(sessionInvalidationBusProvider);
    bus.attach(_onSessionInvalidated);
    ref.onDispose(bus.detach);

    if (!_startedRestore) {
      _startedRestore = true;
      Future.microtask(restoreSession);
    }

    return const AuthState.unknown();
  }

  void _onSessionInvalidated(String reason) {
    if (state.status == AuthStatus.unauthenticated) return;
    state = AuthState.unauthenticated(sessionNotice: reason);
  }

  Future<void> restoreSession() async {
    state = const AuthState.unknown();
    final repo = ref.read(authRepositoryProvider);

    try {
      final token = await repo.readStoredToken();
      if (token == null) {
        state = const AuthState.unauthenticated();
        return;
      }

      final user = await repo.me();
      state = AuthState.authenticated(user);

      // Rotasi token proaktif jika masa berlaku tersisa < 7 hari (paritas API v1).
      final expiresAt = repo.lastTokenExpiresAt;
      if (expiresAt != null &&
          expiresAt.difference(DateTime.now().toUtc()).inDays < 7) {
        try {
          final refreshed = await repo.refreshToken();
          state = AuthState.authenticated(refreshed.user);
        } catch (_) {
          // Biarkan sesi aktif saat ini tetap berjalan; sliding expiry backend aktif.
        }
      }
    } on ApiException catch (e) {
      if (e.isUnauthorized || e.isAccountDisabled) {
        await repo.clearStoredToken();
        state = AuthState.unauthenticated(sessionNotice: e.message);
        return;
      }
      // Jangan hapus token saat offline/server down; beri opsi coba lagi.
      state = AuthState.unknown(restoreError: e.message);
    } catch (_) {
      state = const AuthState.unknown(
        restoreError: 'Gagal memeriksa sesi. Silakan coba lagi.',
      );
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    final getDeviceName = ref.read(deviceNameProvider);
    final deviceName = await getDeviceName();

    final response = await repo.login(
      email: email,
      password: password,
      deviceName: deviceName,
    );

    state = AuthState.authenticated(response.user);
  }

  Future<void> refreshMe() async {
    if (state.status != AuthStatus.authenticated) return;
    final repo = ref.read(authRepositoryProvider);
    final user = await repo.me();
    state = AuthState.authenticated(user);
  }

  Future<String> updateAvatar(String filePath) async {
    final result = await ref.read(authRepositoryProvider).uploadAvatar(filePath);
    state = AuthState.authenticated(result.user);
    return result.message;
  }

  Future<String> removeAvatar() async {
    final result = await ref.read(authRepositoryProvider).removeAvatar();
    state = AuthState.authenticated(result.user);
    return result.message;
  }

  Future<void> logout() async {
    final repo = ref.read(authRepositoryProvider);
    await repo.logout();
    state = const AuthState.unauthenticated();
  }

  Future<int?> logoutAll() async {
    final repo = ref.read(authRepositoryProvider);
    final count = await repo.logoutAll();
    state = const AuthState.unauthenticated();
    return count;
  }

  Future<void> resetToLogin() async {
    final repo = ref.read(authRepositoryProvider);
    await repo.clearStoredToken();
    state = const AuthState.unauthenticated();
  }

  void clearNotice() {
    if (state.sessionNotice != null) {
      state = const AuthState.unauthenticated();
    }
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

/// Bytes foto profil pengguna (in-memory only, otomatis dibuang saat tidak dipakai).
final userAvatarBytesProvider = FutureProvider.autoDispose
    .family<Uint8List, String>((ref, attachmentId) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) {
    throw StateError('Pengguna belum terautentikasi.');
  }
  return ref.read(authRepositoryProvider).fetchAvatarBytes(attachmentId);
});
