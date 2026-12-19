import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'agrosmart_auth_token';
  static String? _memoryFallback;

  static Future<String?> read() async {
    try {
      return await _storage.read(key: _tokenKey) ?? _memoryFallback;
    } catch (_) {
      return _memoryFallback;
    }
  }

  static Future<void> write(String token) async {
    _memoryFallback = token;
    try {
      await _storage.write(key: _tokenKey, value: token);
    } catch (_) {}
  }

  static Future<void> clear() async {
    _memoryFallback = null;
    try {
      await _storage.delete(key: _tokenKey);
    } catch (_) {}
  }
}
