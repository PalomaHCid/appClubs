import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Guarda el token de sesión en almacenamiento seguro del dispositivo.
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'auth_token';

  final FlutterSecureStorage _storage;

  Future<String?> read() async {
    try {
      return await _storage.read(key: _tokenKey);
    } catch (_) {
      // Si el almacenamiento está dañado se trata como "sin sesión".
      return null;
    }
  }

  Future<void> write(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<void> delete() async {
    try {
      await _storage.delete(key: _tokenKey);
    } catch (_) {
      // No hay nada más que hacer: el token quedará inválido en el back.
    }
  }
}
