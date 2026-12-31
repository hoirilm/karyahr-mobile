import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Penyimpanan preferensi ringan yang terkait keamanan/kenyamanan sesi
/// (email terakhir & status Kunci Aplikasi) menggunakan Keystore/Keychain.
/// **Tidak pernah** menyimpan kata sandi plaintext atau data PII sensitif.
class AppPreferences {
  AppPreferences({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _lastEmailKey = 'karyahr_last_email';
  static const String _appLockKey = 'karyahr_app_lock_enabled';

  final FlutterSecureStorage _storage;

  Future<String?> readLastEmail() async {
    try {
      final value = await _storage.read(key: _lastEmailKey);
      if (value == null || value.trim().isEmpty) return null;
      return value.trim();
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> writeLastEmail(String email) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty) return;
    try {
      await _storage.write(key: _lastEmailKey, value: trimmed);
    } on PlatformException {
      // Abaikan jika platform tidak mendukung secure storage.
    } on MissingPluginException {
      // Abaikan di environment uji tanpa plugin native.
    }
  }

  Future<bool> readAppLockEnabled() async {
    try {
      final value = await _storage.read(key: _appLockKey);
      return value == 'true';
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> writeAppLockEnabled(bool enabled) async {
    try {
      await _storage.write(key: _appLockKey, value: enabled ? 'true' : 'false');
    } on PlatformException {
      // Abaikan jika platform tidak mendukung secure storage.
    } on MissingPluginException {
      // Abaikan di environment uji tanpa plugin native.
    }
  }
}

final appPreferencesProvider = Provider<AppPreferences>(
  (ref) => AppPreferences(),
);
