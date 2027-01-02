import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/secure_token_storage.dart';
import 'models/auth_models.dart';

/// Repository autentikasi yang berinteraksi dengan endpoint `/api/v1/auth/*`
/// dan menyimpan Sanctum Bearer token di [TokenStorage].
class AuthRepository {
  AuthRepository({
    required this._apiClient,
    required this._tokenStorage,
  });

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;
  DateTime? _lastTokenExpiresAt;

  /// Kedaluwarsa Sanctum token terakhir yang dikembalikan server (`GET /auth/me`).
  DateTime? get lastTokenExpiresAt => _lastTokenExpiresAt;

  Future<String?> readStoredToken() => _tokenStorage.readToken();

  Future<void> clearStoredToken() => _tokenStorage.deleteToken();

  Future<LoginResponse> login({
    required String email,
    required String password,
    required String deviceName,
  }) async {
    final response = await _apiClient.post(
      '/auth/login',
      skipAuth: true,
      data: {
        'email': email.trim().toLowerCase(),
        'password': password,
        'device_name': deviceName,
      },
    );

    final data = response.data;
    if (data == null) {
      throw const ApiException(message: 'Respons login dari server kosong.');
    }

    final parsed = LoginResponse.fromJson(data);
    if (parsed.token.isEmpty) {
      throw const ApiException(message: 'Token sesi tidak diterima dari server.');
    }

    await _tokenStorage.writeToken(parsed.token);
    return parsed;
  }

  Future<AuthUser> me() async {
    final response = await _apiClient.get('/auth/me');
    final data = response.data;
    final rawExpiry = data?['token_expires_at']?.toString();
    _lastTokenExpiresAt =
        rawExpiry != null ? DateTime.tryParse(rawExpiry) : null;
    final userRaw = data?['user'];
    if (userRaw is! Map<String, dynamic>) {
      throw const ApiException(message: 'Data profil pengguna tidak valid.');
    }
    return AuthUser.fromJson(userRaw);
  }

  /// Rotasi eksplisit Sanctum token (`POST /auth/refresh`) saat masa berlaku menipis.
  Future<LoginResponse> refreshToken() async {
    final response = await _apiClient.post('/auth/refresh');
    final data = response.data;
    if (data == null) {
      throw const ApiException(message: 'Respons refresh sesi kosong.');
    }
    final parsed = LoginResponse.fromJson(data);
    if (parsed.token.isNotEmpty) {
      await _tokenStorage.writeToken(parsed.token);
    }
    return parsed;
  }

  Future<void> logout() async {
    try {
      await _apiClient.post('/auth/logout');
    } catch (_) {
      // Logout lokal tetap dijalankan meski koneksi bermasalah.
    } finally {
      await _tokenStorage.deleteToken();
    }
  }

  Future<int?> logoutAll() async {
    final response = await _apiClient.post('/auth/logout-all');
    await _tokenStorage.deleteToken();
    final rawCount = response.data?['revoked_count'];
    if (rawCount is int) return rawCount;
    if (rawCount is num) return rawCount.toInt();
    return null;
  }

  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
    bool revokeOtherSessions = true,
  }) async {
    final response = await _apiClient.post(
      '/auth/password',
      data: {
        'current_password': currentPassword,
        'password': newPassword,
        'password_confirmation': confirmPassword,
        'revoke_other_sessions': revokeOtherSessions,
      },
    );
    return (response.data?['message'] as String?)?.trim() ??
        'Kata sandi berhasil diperbarui.';
  }

  Future<({String message, AuthUser user})> uploadAvatar(String filePath) async {
    final formData = FormData.fromMap({
      'avatar': await MultipartFile.fromFile(
        filePath,
        filename: filePath.split('/').last,
      ),
    });
    final response = await _apiClient.postMultipart(
      '/auth/avatar',
      formData: formData,
    );
    final rawUser = response.data?['user'];
    if (rawUser is! Map<String, dynamic>) {
      throw const ApiException(message: 'Respons profil pengguna tidak valid.');
    }
    return (
      message: (response.data?['message'] as String?)?.trim() ??
          'Foto profil berhasil diperbarui.',
      user: AuthUser.fromJson(rawUser),
    );
  }

  Future<({String message, AuthUser user})> removeAvatar() async {
    final response = await _apiClient.delete('/auth/avatar');
    final rawUser = response.data?['user'];
    if (rawUser is! Map<String, dynamic>) {
      throw const ApiException(message: 'Respons profil pengguna tidak valid.');
    }
    return (
      message: (response.data?['message'] as String?)?.trim() ??
          'Foto profil berhasil dihapus.',
      user: AuthUser.fromJson(rawUser),
    );
  }

  Future<Uint8List> fetchAvatarBytes(String attachmentId) {
    return _apiClient.getBytes(
      '/attachments/$attachmentId',
      queryParameters: const {'inline': 1},
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    apiClient: ref.watch(apiClientProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
  ),
);
