import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/constants/firestore_collections.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../core/storage/token_storage.dart';
import '../models/auth_session.dart';
import '../models/user_model.dart';

/// Acceso a la sesión del usuario.
///
/// Login, sesión y logout ya usan la API. El registro y la recuperación
/// de contraseña siguen en Firebase hasta migrarlos.
class AuthRepository {
  AuthRepository({
    required this._api,
    required this._tokenStorage,
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final ApiClient _api;
  final TokenStorage _tokenStorage;
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(FirestoreCollections.users);

  // ---------------------------------------------------------------------
  // API
  // ---------------------------------------------------------------------

  /// `POST /auth/login`. Guarda el token si el inicio de sesión es correcto.
  /// Lanza [ApiException] con el error que envía el back.
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final data = await _api.post<Map<String, dynamic>>(
      '/auth/login',
      body: {
        'correoPersonal': email.trim(),
        'password': password,
      },
      auth: false,
    );

    final session = AuthSession.fromApi(data);
    await _tokenStorage.write(session.token);
    return session.user;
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
  Future<void> clearLocalSession() => _tokenStorage.delete();

  // ---------------------------------------------------------------------
  // Firebase (pendiente de migrar a la API)
  // ---------------------------------------------------------------------

  Future<UserModel> registerStudent({
    required String fullName,
    required String email,
    required String password,
  }) async {
    UserCredential? credential;

    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user!;

      await user.updateDisplayName(fullName.trim());

      final userModel = UserModel(
        uid: user.uid,
        fullName: fullName.trim(),
        email: email.trim(),
        role: UserRole.estudiante,
      );

      await _users.doc(user.uid).set(userModel.toMap());

      return userModel;
    } catch (e) {
      // Si falla la creación del perfil, eliminamos la cuenta
      // recién creada para evitar usuarios incompletos.
      if (credential?.user != null) {
        try {
          await credential!.user!.delete();
        } catch (_) {
          // Si no es posible eliminarla, se conserva el error original.
        }
      }

      rethrow;
    }
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }
}
