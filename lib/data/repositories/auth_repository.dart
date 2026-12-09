import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../core/storage/token_storage.dart';
import '../models/auth_session.dart';
import '../models/register_data.dart';
import '../models/user_model.dart';

/// Sesión del usuario contra la API: login, registro, recuperación y logout.
///
/// Todos los métodos lanzan [ApiException] con el error que envía el back.
class AuthRepository {
  AuthRepository({required this._api, required this._tokenStorage});

  final ApiClient _api;
  final TokenStorage _tokenStorage;

  Future<UserModel> editProfile(Map<String, dynamic> data) async {
    return UserModel.fromApi(
      await _api.patch<Map<String, dynamic>>('/usuarios/me', body: data),
    );
  }

  Future<void> changePassword(String current, String next) async {
    await _api.patch<Object?>(
      '/usuarios/me/password',
      body: {'passwordActual': current, 'passwordNueva': next},
    );
  }

  Future<UserModel> uploadAvatar(List<int> bytes, String filename) async {
    final data = await _api.putFile<Map<String, dynamic>>(
      '/usuarios/me/avatar',
      field: 'avatar',
      bytes: bytes,
      filename: filename,
    );
    return UserModel.fromApi(data);
  }

  Future<UserModel> removeAvatar() async {
    final data = await _api.delete<Map<String, dynamic>>('/usuarios/me/avatar');
    return UserModel.fromApi(data);
  }

  /// `POST /auth/login`. Guarda el token si el inicio de sesión es correcto.
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final data = await _api.post<Map<String, dynamic>>(
      '/auth/login',
      body: {'correoPersonal': email.trim(), 'password': password},
      auth: false,
    );

    final session = AuthSession.fromApi(data);
    await _tokenStorage.write(session.token);
    return session.user;
  }

  /// `POST /auth/registro`. Crea la cuenta (siempre rol ESTUDIANTE);
  /// no inicia sesión.
  Future<void> registerStudent(RegisterData data) async {
    await _api.post<Object?>('/auth/registro', body: data.toApi(), auth: false);
  }

  /// `POST /auth/recuperar`. Envía un código al correo; el back responde
  /// igual exista o no el correo.
  Future<void> requestPasswordReset(String email) async {
    await _api.post<Object?>(
      '/auth/recuperar',
      body: {'correoPersonal': email.trim()},
      auth: false,
    );
  }

  /// `POST /auth/recuperar/verificar`. Comprueba el código sin consumirlo;
  /// un código incorrecto cuenta como intento (al quinto responde 429).
  Future<void> verifyResetCode({
    required String email,
    required String code,
  }) async {
    final data = await _api.post<Map<String, dynamic>>(
      '/auth/recuperar/verificar',
      body: {'correoPersonal': email.trim(), 'codigo': code.trim()},
      auth: false,
    );

    if (data['valido'] != true) {
      throw const ApiException.invalidResponse();
    }
  }

  /// `POST /auth/restablecer`. Cambia la contraseña con el código; el back
  /// cierra la sesión abierta, así que también se borra el token local.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await _api.post<Object?>(
      '/auth/restablecer',
      body: {
        'correoPersonal': email.trim(),
        'codigo': code.trim(),
        'passwordNueva': newPassword,
      },
      auth: false,
    );
    await _tokenStorage.delete();
  }

  /// Restaura la sesión al abrir la app con `GET /auth/me`.
  ///
  /// Devuelve `null` si no hay token guardado o si el back lo rechaza (401).
  /// Si la API no responde (sin red), lanza [ApiException] y el token se
  /// conserva para intentarlo de nuevo.
  Future<UserModel?> restoreSession() async {
    final token = await _tokenStorage.read();
    if (token == null || token.isEmpty) return null;

    try {
      final data = await _api.get<Map<String, dynamic>>('/auth/me');
      final session = AuthSession.fromApi(data);
      // El back entrega un token nuevo y el anterior deja de servir.
      await _tokenStorage.write(session.token);
      return session.user;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _tokenStorage.delete();
        return null;
      }
      rethrow;
    }
  }

  /// `POST /auth/logout`. El token local se borra aunque la petición falle.
  Future<void> logout() async {
    try {
      await _api.post<Object?>('/auth/logout');
    } finally {
      await _tokenStorage.delete();
    }
  }

  /// Borra el token local sin llamar a la API (p. ej. después de un 401).
  Future<void> deleteAccount() async {
    await _api.delete<Map<String, dynamic>>('/usuarios/me');
    await _tokenStorage.delete();
  }

  Future<void> clearLocalSession() => _tokenStorage.delete();
}
