import 'package:flutter/foundation.dart';

/// Konfigurasi runtime aplikasi KaryaHR Mobile.
///
/// Nilai `API_BASE_URL` disuntikkan saat build/run via:
/// `flutter run --dart-define=API_BASE_URL=https://<subdomain>.trycloudflare.com/api/v1`
abstract final class AppConfig {
  static const String appName = 'KaryaHR';

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// URL dasar API v1 tanpa trailing slash.
  ///
  /// Fallback default menggunakan Android Emulator loopback (`10.0.2.2`) pada
  /// platform Android dan localhost pada iOS/desktop agar langsung siap diuji.
  static String get apiBaseUrl {
    final raw = _envBaseUrl.trim();
    if (raw.isNotEmpty) {
      return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://127.0.0.1:8000/api/v1';
  }

  /// Apakah base URL dikonfigurasi secara eksplisit melalui `--dart-define`.
  static bool get hasCustomBaseUrl => _envBaseUrl.trim().isNotEmpty;

  /// Host ringkas untuk ditampilkan di indikator environment (mode debug).
  static String get apiHost {
    final uri = Uri.tryParse(apiBaseUrl);
    if (uri == null || uri.host.isEmpty) return apiBaseUrl;
    final portSuffix = uri.hasPort ? ':${uri.port}' : '';
    return '${uri.scheme}://${uri.host}$portSuffix';
  }

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 25);

  static const String defaultTimezone = 'Asia/Jakarta';
}
