import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/constants/firestore_collections.dart';
import '../models/user_model.dart';

/// Acceso a Firebase Authentication y a los perfiles de usuario.
class AuthRepository {
  AuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(FirestoreCollections.users);

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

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

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final profile = await getUserProfile(credential.user!.uid);

    if (profile == null) {
      await _auth.signOut();
      throw Exception('No se encontró el perfil del usuario.');
    }

    return profile;
  }

  Future<void> logout() => _auth.signOut();

  Future<void> sendPasswordResetEmail(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<UserModel?> getUserProfile(String uid) async {
    final document = await _users.doc(uid).get();
    final data = document.data();

    if (!document.exists || data == null) {
      return null;
    }

    return UserModel.fromMap(document.id, data);
  }
}
