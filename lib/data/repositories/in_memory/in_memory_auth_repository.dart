import 'dart:async';

import '../../mock/mock_data.dart';
import '../../models/user_model.dart';
import '../auth_repository.dart';

/// Autenticación simulada en memoria, solo para desarrollo del frontend.
class InMemoryAuthRepository implements AuthRepository {
  InMemoryAuthRepository() {
    _accounts[MockData.demoEmail] =
        (password: MockData.demoPassword, profile: MockData.demoStudent);
  }

  static const Duration _delay = Duration(milliseconds: 400);

  final Map<String, ({String password, UserModel profile})> _accounts = {};
  final StreamController<String?> _changes =
      StreamController<String?>.broadcast();

  String? _currentUserId;

  @override
  String? get currentUserId => _currentUserId;

  @override
  Stream<String?> get authStateChanges async* {
    yield _currentUserId;
    yield* _changes.stream;
  }

  void _setCurrentUser(String? uid) {
    _currentUserId = uid;
    _changes.add(uid);
  }

  @override
  Future<UserModel> registerStudent({
    required String fullName,
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(_delay);

    final normalizedEmail = email.trim().toLowerCase();

    if (_accounts.containsKey(normalizedEmail)) {
      throw const AuthException('Este correo ya tiene una cuenta registrada.');
    }

    if (password.length < 6) {
      throw const AuthException(
        'La contraseña debe tener al menos 6 caracteres.',
      );
    }

    final profile = UserModel(
      uid: 'user-${DateTime.now().microsecondsSinceEpoch}',
      fullName: fullName.trim(),
      email: normalizedEmail,
      role: UserRole.estudiante,
    );

    _accounts[normalizedEmail] = (password: password, profile: profile);
    _setCurrentUser(profile.uid);

    return profile;
  }

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(_delay);

    final account = _accounts[email.trim().toLowerCase()];

    if (account == null || account.password != password) {
      throw const AuthException('Correo o contraseña incorrectos.');
    }

    _setCurrentUser(account.profile.uid);

    return account.profile;
  }

  @override
  Future<void> logout() async {
    _setCurrentUser(null);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    // Sin backend no se envían correos; solo se simula la espera.
    await Future<void>.delayed(_delay);
  }

  @override
  Future<UserModel?> getUserProfile(String uid) async {
    for (final account in _accounts.values) {
      if (account.profile.uid == uid) return account.profile;
    }
    return null;
  }
}
