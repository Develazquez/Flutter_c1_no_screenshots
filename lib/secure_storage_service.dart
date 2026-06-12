import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage();

  static const _tokenKey = 'session_token';
  static const _timeoutKey = 'session_timeout_timestamp';

  // 4 campos sensibles
  static const _savedPasswordsKey = 'saved_passwords';
  static const _privateNotesKey = 'private_notes';
  static const _phoneNumberKey = 'phone_number';
  static const _biometricKey = 'biometric_key';
  static const _creditCardKey = 'credit_card';

  /// Guarda el token simulado y la marca de tiempo en la que expiró la sesión
  /// por inactividad. También se puede usar para guardar el límite de tiempo.
  static Future<void> saveSessionData(String token, String timeoutTimestamp) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _timeoutKey, value: timeoutTimestamp);
  }

  /// Limpia los datos de sesión almacenados y todos los campos sensibles.
  static Future<void> clearSessionData() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _timeoutKey);
    await _storage.delete(key: _savedPasswordsKey);
    await _storage.delete(key: _privateNotesKey);
    await _storage.delete(key: _phoneNumberKey);
    await _storage.delete(key: _biometricKey);
    await _storage.delete(key: _creditCardKey);
  }

  /// Guarda los datos sensibles ingresados por el usuario
  static Future<void> saveSensitiveData(String passwords, String notes, String phone, String creditCard) async {
    await _storage.write(key: _savedPasswordsKey, value: passwords);
    await _storage.write(key: _privateNotesKey, value: notes);
    await _storage.write(key: _phoneNumberKey, value: phone);
    await _storage.write(key: _creditCardKey, value: creditCard);
  }

  /// Recupera los datos sensibles
  static Future<Map<String, String?>> getSensitiveData() async {
    return {
      'passwords': await _storage.read(key: _savedPasswordsKey),
      'notes': await _storage.read(key: _privateNotesKey),
      'phone': await _storage.read(key: _phoneNumberKey),
      'creditCard': await _storage.read(key: _creditCardKey),
    };
  }

  /// Manejo de la llave biométrica
  static Future<void> saveBiometricKey(String key) async {
    await _storage.write(key: _biometricKey, value: key);
  }

  static Future<bool> hasBiometricKey() async {
    final key = await _storage.read(key: _biometricKey);
    return key != null && key.isNotEmpty;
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
