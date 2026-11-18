import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Estado de la sesión y del perfil del usuario actual.
///
/// También lo usa el router para decidir a qué pantalla redirigir.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository) {
    _subscription = _repository.authStateChanges.listen(_onAuthChanged);
  }

  final AuthRepository _repository;
  late final StreamSubscription<String?> _subscription;

  AuthStatus _status = AuthStatus.unknown;
  String? _uid;
  UserModel? _profile;
  bool _isLoadingProfile = false;

  AuthStatus get status => _status;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  String? get uid => _uid;
  UserModel? get profile => _profile;
  bool get isLoadingProfile => _isLoadingProfile;

  Future<void> _onAuthChanged(String? userId) async {
    _uid = userId;

    if (userId == null) {
      _status = AuthStatus.unauthenticated;
      _profile = null;
      _isLoadingProfile = false;
      notifyListeners();
      return;
    }

    _status = AuthStatus.authenticated;
    notifyListeners();

    if (_profile?.uid != userId) {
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
      // se notifica la sesión; no sobrescribimos uno ya cargado.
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
      return _errorMessage(
        e,
        'No fue posible iniciar sesión. Intenta nuevamente.',
      );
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
      return _errorMessage(
        e,
        'No fue posible crear la cuenta. Intenta nuevamente.',
      );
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

  /// Usa el mensaje del repositorio si es un error conocido; si no,
  /// muestra uno genérico.
  String _errorMessage(Object error, String fallback) {
    return error is AuthException ? error.message : fallback;
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
