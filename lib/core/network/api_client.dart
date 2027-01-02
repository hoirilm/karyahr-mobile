import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../storage/secure_token_storage.dart';
import 'api_exception.dart';

/// Callback ketika server mengembalikan `401` (token kedaluwarsa/dicabut)
/// atau `403` karena akun dinonaktifkan (`EnsureActiveApiUser`).
typedef SessionInvalidatedCallback = void Function(String reason);

/// Provider callback invalidasi sesi agar `ApiClient` tidak bergantung
/// secara siklik pada `AuthController`.
class SessionInvalidationBus {
  SessionInvalidatedCallback? _listener;

  void attach(SessionInvalidatedCallback listener) {
    _listener = listener;
  }

  void detach() {
    _listener = null;
  }

  void notify(String reason) {
    _listener?.call(reason);
  }
}

final sessionInvalidationBusProvider = Provider<SessionInvalidationBus>(
  (ref) => SessionInvalidationBus(),
);

/// HTTP client terpusat untuk KaryaHR API v1 (`/api/v1/*`).
///
/// Menjamin:
/// - Header `Accept: application/json` di setiap request.
/// - Header `Authorization: Bearer <token>` jika token tersedia di secure storage.
/// - Tidak pernah mencetak token atau PII ke console log.
/// - Menangani `401` & `403` akun nonaktif dengan menghapus token dan memicu redirect Login.
class ApiClient {
  ApiClient({
    required this._tokenStorage,
    required this._invalidationBus,
    Dio? dio,
    String? baseUrl,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
                connectTimeout: AppConfig.connectTimeout,
                receiveTimeout: AppConfig.receiveTimeout,
                sendTimeout: AppConfig.sendTimeout,
                headers: const {
                  'Accept': 'application/json',
                },
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _attachAuthHeader,
        onError: _handleError,
      ),
    );
  }

  final Dio _dio;
  final TokenStorage _tokenStorage;
  final SessionInvalidationBus _invalidationBus;
  bool _invalidating = false;

  /// Flag `extra` untuk menandai endpoint publik (mis. `/auth/login`)
  /// agar tidak memicu invalidasi sesi saat server menolak kredensial.
  static const String skipAuthKey = 'skip_auth';

  Future<void> _attachAuthHeader(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.headers['Accept'] = 'application/json';
    final skipAuth = options.extra[skipAuthKey] == true;
    if (!skipAuth) {
      final token = await _tokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  Future<void> _handleError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final skipAuth = error.requestOptions.extra[skipAuthKey] == true;
    final apiError = ApiException.fromDio(error);

    if (!skipAuth &&
        (apiError.isUnauthorized || apiError.isAccountDisabled) &&
        !_invalidating) {
      _invalidating = true;
      try {
        await _tokenStorage.deleteToken();
        _invalidationBus.notify(apiError.message);
      } finally {
        _invalidating = false;
      }
    }

    handler.next(error);
  }

  Future<Response<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool skipAuth = false,
  }) async {
    try {
      return await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: queryParameters,
        options: Options(extra: {skipAuthKey: skipAuth}),
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Response<Map<String, dynamic>>> post(
    String path, {
    Object? data,
    bool skipAuth = false,
  }) async {
    try {
      return await _dio.post<Map<String, dynamic>>(
        path,
        data: data,
        options: Options(extra: {skipAuthKey: skipAuth}),
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Response<Map<String, dynamic>>> delete(String path) async {
    try {
      return await _dio.delete<Map<String, dynamic>>(path);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Response<Map<String, dynamic>>> postMultipart(
    String path, {
    required FormData formData,
    Duration? sendTimeout,
  }) async {
    try {
      return await _dio.post<Map<String, dynamic>>(
        path,
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
          sendTimeout: sendTimeout ?? const Duration(seconds: 45),
        ),
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Ambil bytes lampiran privat (in-memory only, tidak pernah di-cache ke disk).
  Future<Uint8List> getBytes(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.get<List<int>>(
        path,
        queryParameters: queryParameters,
        options: Options(responseType: ResponseType.bytes),
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        throw const ApiException(message: 'File lampiran kosong.');
      }
      return Uint8List.fromList(data);
    } on DioException catch (e) {
      final raw = e.response?.data;
      if (raw is List<int> && raw.isNotEmpty) {
        final contentType =
            (e.response?.headers.value('content-type') ?? '').toLowerCase();
        if (contentType.contains('json')) {
          try {
            final decoded = jsonDecode(utf8.decode(raw));
            if (decoded is Map<String, dynamic>) {
              final msg = decoded['message']?.toString().trim();
              if (msg != null && msg.isNotEmpty) {
                throw ApiException(
                  message: msg,
                  statusCode: e.response?.statusCode,
                );
              }
            }
          } on ApiException {
            rethrow;
          } catch (_) {
            // Fall through to standard Dio conversion.
          }
        }
      }
      throw ApiException.fromDio(e);
    }
  }
}

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    tokenStorage: ref.watch(tokenStorageProvider),
    invalidationBus: ref.watch(sessionInvalidationBusProvider),
  ),
);
