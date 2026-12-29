import 'package:dio/dio.dart';

/// Exception terstruktur untuk seluruh error HTTP/jaringan API KaryaHR.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
    this.isUnauthorized = false,
    this.isAccountDisabled = false,
    this.isNetworkError = false,
  });

  final String message;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;
  final bool isUnauthorized;
  final bool isAccountDisabled;
  final bool isNetworkError;

  /// Ambil pesan error pertama untuk field tertentu (dari validasi Laravel 422).
  String? firstFieldError(String field) {
    final errors = fieldErrors[field];
    if (errors == null || errors.isEmpty) return null;
    return errors.first;
  }

  /// Konversi [DioException] menjadi [ApiException] dengan pesan ramah pengguna.
  factory ApiException.fromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          message: 'Koneksi ke server melebihi batas waktu. Coba lagi.',
          isNetworkError: true,
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          message:
              'Tidak dapat terhubung ke server. Periksa koneksi internet atau alamat API.',
          isNetworkError: true,
        );
      case DioExceptionType.cancel:
        return const ApiException(message: 'Permintaan dibatalkan.');
      case DioExceptionType.badCertificate:
        return const ApiException(
          message: 'Sertifikat keamanan server tidak valid.',
          isNetworkError: true,
        );
      case DioExceptionType.badResponse:
        return _fromResponse(error.response);
      case DioExceptionType.unknown:
        return const ApiException(
          message: 'Terjadi gangguan jaringan. Silakan coba beberapa saat lagi.',
          isNetworkError: true,
        );
    }
  }

  static ApiException _fromResponse(Response<dynamic>? response) {
    final status = response?.statusCode;
    final data = response?.data;

    String? serverMessage;
    final fieldErrors = <String, List<String>>{};

    if (data is Map<String, dynamic>) {
      final rawMessage = data['message'];
      if (rawMessage is String && rawMessage.trim().isNotEmpty) {
        serverMessage = rawMessage.trim();
      }
      final rawErrors = data['errors'];
      if (rawErrors is Map) {
        for (final entry in rawErrors.entries) {
          final key = entry.key.toString();
          final value = entry.value;
          if (value is List) {
            fieldErrors[key] = value.map((e) => e.toString()).toList();
          } else if (value is String) {
            fieldErrors[key] = [value];
          }
        }
      }
    }

    if (status == 401) {
      return ApiException(
        statusCode: 401,
        isUnauthorized: true,
        message: serverMessage ?? 'Sesi Anda telah berakhir. Silakan masuk kembali.',
      );
    }

    if (status == 403) {
      final lower = (serverMessage ?? '').toLowerCase();
      final disabled =
          lower.contains('dinonaktifkan') || lower.contains('nonaktif');
      return ApiException(
        statusCode: 403,
        isAccountDisabled: disabled,
        message: serverMessage ??
            'Anda tidak memiliki izin untuk mengakses layanan ini.',
      );
    }

    if (status == 422) {
      final firstValidationMessage = fieldErrors.values
          .expand((list) => list)
          .cast<String?>()
          .firstWhere((e) => e != null && e.isNotEmpty, orElse: () => null);
      return ApiException(
        statusCode: 422,
        fieldErrors: fieldErrors,
        message: firstValidationMessage ??
            serverMessage ??
            'Data yang dikirim belum valid.',
      );
    }

    if (status == 429) {
      return const ApiException(
        statusCode: 429,
        message:
            'Terlalu banyak percobaan. Tunggu sebentar sebelum mencoba lagi.',
      );
    }

    if (status != null && status >= 500) {
      return ApiException(
        statusCode: status,
        message: 'Server sedang mengalami gangguan ($status). Coba lagi nanti.',
      );
    }

    return ApiException(
      statusCode: status,
      fieldErrors: fieldErrors,
      message: serverMessage ?? 'Permintaan tidak dapat diproses.',
    );
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}
