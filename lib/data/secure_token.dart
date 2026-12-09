import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class GitHubTokenStore {
  Future<String?> readToken();
  Future<void> saveToken(String token);
  Future<void> deleteToken();
}

/// Android Keystore-backed token storage. Secrets never enter preferences or logs.
class SecureTokenStore implements GitHubTokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _tokenKey = 'github.personal_access_token';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> readToken() async {
    final token = await _storage.read(key: _tokenKey);
    if (token == null || token.trim().isEmpty) return null;
    return token.trim();
  }

  @override
  Future<void> saveToken(String token) async {
    final value = token.trim();
    if (value.isEmpty) {
      throw ArgumentError.value(token, 'token', 'Token must not be empty');
    }
    await _storage.write(key: _tokenKey, value: value);
  }

  @override
  Future<void> deleteToken() async => _storage.delete(key: _tokenKey);
}
