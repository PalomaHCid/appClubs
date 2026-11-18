import '../models/user_model.dart';

/// Error de autenticación con un mensaje listo para mostrar al usuario.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Contrato de autenticación y perfiles de usuario.
///
/// La app solo depende de esta interfaz. Hoy se usa
/// `InMemoryAuthRepository`; más adelante se agregará la implementación
/// con el backend (Supabase) sin cambiar providers ni pantallas.
abstract class AuthRepository {
  /// Id del usuario con sesión activa, o `null` si no hay sesión.
  String? get currentUserId;

  /// Emite el id del usuario cada vez que inicia o cierra sesión.
  /// El primer valor es el estado actual.
  Stream<String?> get authStateChanges;

  Future<UserModel> registerStudent({
    required String fullName,
    required String email,
    required String password,
  });

  Future<UserModel> login({
    required String email,
    required String password,
  });

  Future<void> logout();

  Future<void> sendPasswordResetEmail(String email);

  Future<UserModel?> getUserProfile(String uid);
}
