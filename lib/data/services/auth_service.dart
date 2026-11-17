
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Usuario actualmente autenticado.
  User? get currentUser => _auth.currentUser;

  // Escuchar cambios en la sesión.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Registrar estudiante.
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
        role: 'estudiante',
      );

      await _firestore
          .collection('users')
          .doc(user.uid)
          .set(userModel.toMap());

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

  // Iniciar sesión.
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user!;

    final document = await _firestore
        .collection('users')
        .doc(user.uid)
        .get();

    if (!document.exists || document.data() == null) {
      await _auth.signOut();
      throw Exception('No se encontró el perfil del usuario.');
    }

    return UserModel.fromMap(
      user.uid,
      document.data()!,
    );
  }

  // Cerrar sesión.
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Recuperar contraseña.
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }

  // Obtener el perfil del usuario.
  Future<UserModel?> getUserProfile(String uid) async {
    final document = await _firestore
        .collection('users')
        .doc(uid)
        .get();

    if (!document.exists || document.data() == null) {
      return null;
    }

    return UserModel.fromMap(
      document.id,
      document.data()!,
    );
  }
}
