import '../../core/network/api_exception.dart';
import 'user_model.dart';

/// Respuesta de `POST /auth/login` y `GET /auth/me`.
class AuthSession {
  const AuthSession({
    required this.token,
    required this.user,
    this.expiresAt,
  });

  factory AuthSession.fromApi(Map<String, dynamic> json) {
    final token = json['token'];
    final usuario = json['usuario'];

    if (token is! String || usuario is! Map<String, dynamic>) {
      throw const ApiException.invalidResponse();
    }

    return AuthSession(
      token: token,
      user: UserModel.fromApi(usuario),
      expiresAt: DateTime.tryParse(json['expiraEn'] as String? ?? ''),
    );
  }

  final String token;
  final UserModel user;
  final DateTime? expiresAt;
}
