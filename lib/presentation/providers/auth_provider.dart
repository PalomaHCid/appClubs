import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/network/api_exception.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Estado de la sesión y del perfil del usuario actual.
///
/// También lo usa el router para decidir a qué pantalla redirigir.
class AuthProvider extends ChangeNotifier {
  /// [unauthorizedEvents] viene de `ApiClient.unauthorizedEvents`: cualquier
  /// 401 con token cierra la sesión local y el router manda al login.
  AuthProvider(
    this._repository, {
    Stream<ApiException>? unauthorizedEvents,
  }) {
    _unauthorizedSubscription =
        unauthorizedEvents?.listen((_) => _expireSession());
    _restoreSession();
  }

  final AuthRepository _repository;
  StreamSubscription<ApiException>? _unauthorizedSubscription;

  AuthStatus _status = AuthStatus.unknown;
  UserModel? _profile;

  AuthStatus get status => _status;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  String? get uid => _profile?.uid;
  UserModel? get profile => _profile;

  /// El perfil llega junto con el token, así que nunca se carga aparte.
  bool get isLoadingProfile => false;

  Future<void> _restoreSession() async {
    try {
      final user = await _repository.restoreSession();
      _setSession(user);
    } on ApiException {
      // Sin conexión con la API: se pide iniciar sesión de nuevo.
      _setSession(null);
    }
  }

  void _setSession(UserModel? user) {
    _profile = user;
    _status =
        user == null ? AuthStatus.unauthenticated : AuthStatus.authenticated;
    notifyListeners();
  }

  Future<void> _expireSession() async {
    if (_status == AuthStatus.unauthenticated) return;
    await _repository.clearLocalSession();
    _setSession(null);
  }

  /// Vuelve a consultar el perfil del usuario con `GET /auth/me`.
  /// Si la API no responde, se conserva el perfil actual.
  Future<void> loadProfile() async {
    try {
      _setSession(await _repository.restoreSession());
    } on ApiException {
      // Sin conexión: se queda el perfil que ya estaba cargado.
    }
  }

  /// Devuelve `null` si el inicio de sesión fue exitoso o el error del back
  /// (mensaje y detalles) para mostrarlo en pantalla.
  Future<ApiException?> login({
    required String email,
    required String password,
  }) async {
    try {
      final user = await _repository.login(email: email, password: password);
      _setSession(user);
      return null;
    } catch (e) {
      return ApiException.from(e);
    }
  }

  // TODO: migrar a POST /auth/registro (pide nombre, apellidos, boleta y
  // fecha de nacimiento, que el formulario actual aún no tiene).
  Future<String?> registerStudent({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      await _repository.registerStudent(
        fullName: fullName,
        email: email,
        password: password,
      );
      return null;
    } catch (e) {
      return _registerErrorMessage(e);
    }
  }

  // TODO: migrar a POST /auth/recuperar.
  Future<String?> sendPasswordResetEmail(String email) async {
    try {
      await _repository.sendPasswordResetEmail(email);
      return null;
    } catch (_) {
      return 'No fue posible procesar la solicitud. Intenta nuevamente.';
    }
  }

  /// Cierra la sesión en el back y en el dispositivo.
  ///
  /// Si la API falla (sin red o token ya vencido) la sesión local se cierra
  /// igual: el token del back queda invalidado en el siguiente login.
  Future<void> logout() async {
    try {
      await _repository.logout();
    } catch (_) {
      // Ignorado a propósito; ver comentario del método.
    }
    _setSession(null);
  }

  String _registerErrorMessage(Object error) {
    final message = error.toString();

    if (message.contains('email-already-in-use')) {
      return 'Este correo ya tiene una cuenta registrada.';
    }

    if (message.contains('weak-password')) {
      return 'La contraseña debe tener al menos 6 caracteres.';
    }

    if (message.contains('invalid-email')) {
      return 'El correo electrónico no es válido.';
    }

    if (message.contains('network-request-failed')) {
      return 'No se pudo conectar. Revisa tu conexión.';
    }

    return 'No fue posible crear la cuenta. Intenta nuevamente.';
  }

  @override
  void dispose() {
    _unauthorizedSubscription?.cancel();
    super.dispose();
  }
}
