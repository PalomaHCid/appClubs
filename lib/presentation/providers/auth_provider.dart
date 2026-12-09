import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/network/api_exception.dart';
import '../../data/models/register_data.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Estado de la sesión y del perfil del usuario actual.
///
/// También lo usa el router para decidir a qué pantalla redirigir.
class AuthProvider extends ChangeNotifier {
  /// [unauthorizedEvents] viene de `ApiClient.unauthorizedEvents`: cualquier
  /// 401 con token cierra la sesión local y el router manda al login.
  AuthProvider(this._repository, {Stream<ApiException>? unauthorizedEvents}) {
    _unauthorizedSubscription = unauthorizedEvents?.listen(
      (_) => _expireSession(),
    );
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
    _status = user == null
        ? AuthStatus.unauthenticated
        : AuthStatus.authenticated;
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

  Future<void> uploadAvatar(List<int> bytes, String filename) async {
    final currentUid = uid;
    final user = await _repository.uploadAvatar(bytes, filename);
    if (isAuthenticated && uid == currentUid && user.uid == currentUid) {
      _setSession(user);
    }
  }

  Future<void> removeAvatar() async {
    final currentUid = uid;
    final user = await _repository.removeAvatar();
    if (isAuthenticated && uid == currentUid && user.uid == currentUid) {
      _setSession(user);
    }
  }

  Future<void> editProfile(Map<String, dynamic> data) async {
    final currentUid = uid;
    final user = await _repository.editProfile(data);
    if (uid == currentUid && isAuthenticated && user.uid == currentUid) {
      _setSession(user);
    }
  }

  Future<void> changePassword(String current, String next) =>
      _repository.changePassword(current, next);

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

  /// Crea la cuenta y, si todo sale bien, inicia sesión con ella.
  ///
  /// Si la cuenta se creó pero el login falla, [RegisterResult.accountCreated]
  /// es `true` para que la pantalla mande al usuario al login.
  Future<RegisterResult> registerStudent(RegisterData data) async {
    try {
      await _repository.registerStudent(data);
    } catch (e) {
      return RegisterResult(error: ApiException.from(e));
    }

    final loginError = await login(
      email: data.personalEmail,
      password: data.password,
    );
    return RegisterResult(error: loginError, accountCreated: true);
  }

  /// Pide el código de recuperación. Devuelve `null` si se envió o el error.
  Future<ApiException?> requestPasswordReset(String email) async {
    try {
      await _repository.requestPasswordReset(email);
      return null;
    } catch (e) {
      return ApiException.from(e);
    }
  }

  /// Verifica el código de recuperación. Devuelve `null` si es válido o el
  /// error del back (p. ej. "El código es incorrecto o ya expiró" con
  /// "Te quedan N intentos" en `details`).
  Future<ApiException?> verifyResetCode({
    required String email,
    required String code,
  }) async {
    try {
      await _repository.verifyResetCode(email: email, code: code);
      return null;
    } catch (e) {
      return ApiException.from(e);
    }
  }

  /// Cambia la contraseña con el código. Devuelve `null` si se cambió.
  Future<ApiException?> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      await _repository.resetPassword(
        email: email,
        code: code,
        newPassword: newPassword,
      );
      return null;
    } catch (e) {
      return ApiException.from(e);
    }
  }

  /// Cierra la sesión en el back y en el dispositivo.
  ///
  /// Si la API falla (sin red o token ya vencido) la sesión local se cierra
  /// igual: el token del back queda invalidado en el siguiente login.
  Future<void> deleteAccount() async {
    final currentUid = uid;
    await _repository.deleteAccount();

    if (uid == currentUid) {
      _setSession(null);
    }
  }

  Future<void> logout() async {
    try {
      await _repository.logout();
    } catch (_) {
      // Ignorado a propósito; ver comentario del método.
    }
    _setSession(null);
  }

  @override
  void dispose() {
    _unauthorizedSubscription?.cancel();
    super.dispose();
  }
}

/// Resultado de [AuthProvider.registerStudent].
class RegisterResult {
  const RegisterResult({this.error, this.accountCreated = false});

  final ApiException? error;

  /// `true` si el back creó la cuenta (aunque el login posterior fallara).
  final bool accountCreated;

  bool get isSuccess => error == null;
}
