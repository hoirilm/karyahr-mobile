import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Kontrak penyimpanan Bearer token yang aman.
/// Token **wajib** disimpan di Keystore/Keychain, bukan `SharedPreferences`.
abstract interface class TokenStorage {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> deleteToken();
}

/// Implementasi [TokenStorage] berbasis `flutter_secure_storage`.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _tokenKey = 'karyahr_sanctum_token';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readToken() async {
    final value = await _storage.read(key: _tokenKey);
    if (value == null || value.isEmpty) return null;
    return value;
  }

  @override
  Future<void> writeToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  @override
  Future<void> deleteToken() async {
    await _storage.delete(key: _tokenKey);
  }
}

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => SecureTokenStorage(),
);
