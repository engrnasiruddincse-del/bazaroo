import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores the auth session token in encrypted storage.
///
/// In demo mode the token is a fake local value; the same class will hold
/// the real JWT/session token once the Django backend issues one.
class SessionStore {
  SessionStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _kToken = 'session_token';

  Future<String?> readToken() async {
    try {
      return await _storage.read(key: _kToken);
    } catch (_) {
      return null;
    }
  }

  Future<void> writeToken(String token) async {
    try {
      await _storage.write(key: _kToken, value: token);
    } catch (_) {
      // Secure storage unavailable (e.g. emulator keystore issue) – the demo
      // session still works via the persisted profile.
    }
  }

  Future<void> clear() async {
    try {
      await _storage.delete(key: _kToken);
    } catch (_) {}
  }
}
