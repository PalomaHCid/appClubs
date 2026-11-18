import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Estado de la sesión y del perfil del usuario actual.
///
/// También lo usa el router para decidir a qué pantalla redirigir.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository) {
    _subscription = _repository.authStateChanges.listen(_onAuthChanged);
  }

  final AuthRepository _repository;
  late final StreamSubscription<User?> _subscription;

  AuthStatus _status = AuthStatus.unknown;
  User? _user;
  UserModel? _profile;
  bool _isLoadingProfile = false;

  AuthStatus get status => _status;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  String? get uid => _user?.uid;
  UserModel? get profile => _profile;
  bool get isLoadingProfile => _isLoadingProfile;

  Future<void> _onAuthChanged(User? user) async {
    _user = user;

    if (user == null) {
      _status = AuthStatus.unauthenticated;
      _profile = null;
      _isLoadingProfile = false;
      notifyListeners();
      return;
    }

    _status = AuthStatus.authenticated;
    notifyListeners();

    if (_profile?.uid != user.uid) {
      await loadProfile();
    }
  }

  /// Vuelve a consultar el perfil del usuario autenticado.
  Future<void> loadProfile() async {
    final currentUid = uid;
    if (currentUid == null) return;

    _isLoadingProfile = true;
    notifyListeners();

    try {
      final profile = await _repository.getUserProfile(currentUid);

      // Durante el registro el perfil puede crearse después de que
      // Firebase notifica la sesión; no sobrescribimos uno ya cargado.
      if (uid == currentUid && (profile != null || _profile == null)) {
        _profile = profile;
      }
    } catch (_) {
      // El perfil queda sin cargar; las pantallas muestran el aviso.
    } finally {
      _isLoadingProfile = false;
      notifyListeners();
    }
  }

  /// Devuelve `null` si el inicio de sesión fue exitoso o el mensaje de
  /// error que se debe mostrar.
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      _profile = await _repository.login(email: email, password: password);
      notifyListeners();
      return null;
    } catch (e) {
      return _loginErrorMessage(e);
    }
  }

  Future<String?> registerStudent({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      _profile = await _repository.registerStudent(
        fullName: fullName,
        email: email,
        password: password,
      );
      notifyListeners();
      return null;
    } catch (e) {
      return _registerErrorMessage(e);
    }
  }

  Future<String?> sendPasswordResetEmail(String email) async {
    try {
      await _repository.sendPasswordResetEmail(email);
      return null;
    } catch (_) {
      return 'No fue posible procesar la solicitud. Intenta nuevamente.';
    }
  }

  Future<String?> logout() async {
    try {
      await _repository.logout();
      return null;
    } catch (_) {
      return 'No se pudo cerrar la sesión.';
    }
  }

  String _loginErrorMessage(Object error) {
    final message = error.toString();

    if (message.contains('invalid-credential') ||
        message.contains('wrong-password') ||
        message.contains('user-not-found')) {
      return 'Correo o contraseña incorrectos.';
    }

    if (message.contains('network-request-failed')) {
      return 'No se pudo conectar. Revisa tu conexión.';
    }

    return 'No fue posible iniciar sesión. Intenta nuevamente.';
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
    _subscription.cancel();
    super.dispose();
  }
}
