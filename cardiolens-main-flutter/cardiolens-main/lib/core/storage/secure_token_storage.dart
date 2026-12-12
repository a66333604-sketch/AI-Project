import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstract secure token storage contract for dependency injection and testing.
abstract interface class TokenStorage {
  Future<void> saveAccessToken(String token);
  Future<String?> getAccessToken();
  Future<bool> hasAccessToken();
  Future<void> clearSession();
}

/// Encrypted JWT token storage backed by Android Keystore / iOS Keychain
/// via `flutter_secure_storage`.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  static const String _accessTokenKey = 'cardiolens_access_token';

  final FlutterSecureStorage _storage;

  @override
  Future<void> saveAccessToken(String token) async {
    await _storage.write(key: _accessTokenKey, value: token);
  }

  @override
  Future<String?> getAccessToken() async {
    try {
      final token = await _storage.read(key: _accessTokenKey);
      if (token == null || token.trim().isEmpty) return null;
      return token;
    } catch (_) {
      // Guard against corrupted keystore entries after OS restore/reinstall.
      await clearSession();
      return null;
    }
  }

  @override
  Future<bool> hasAccessToken() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }

  @override
  Future<void> clearSession() async {
    try {
      await _storage.delete(key: _accessTokenKey);
    } catch (_) {
      // Ignore deletion errors when key does not exist.
    }
  }
}
