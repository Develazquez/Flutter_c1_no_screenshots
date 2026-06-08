import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage();

  static const _tokenKey = 'session_token';
  static const _timeoutKey = 'session_timeout_timestamp';

  /// Guarda el token simulado y la marca de tiempo en la que expiró la sesión
  /// por inactividad. También se puede usar para guardar el límite de tiempo.
  static Future<void> saveSessionData(String token, String timeoutTimestamp) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _timeoutKey, value: timeoutTimestamp);
  }

  /// Limpia los datos de sesión almacenados.
  static Future<void> clearSessionData() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _timeoutKey);
  }

  /// Recupera los datos de la sesión para propósitos de verificación o debugging.
  static Future<Map<String, String?>> getSessionData() async {
    final token = await _storage.read(key: _tokenKey);
    final timeout = await _storage.read(key: _timeoutKey);
    return {
      'token': token,
      'timeoutTimestamp': timeout,
    };
  }
}
