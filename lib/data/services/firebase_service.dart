
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Obtener los clubes registrados en Firestore.
  Stream<QuerySnapshot<Map<String, dynamic>>> getClubsStream() {
    return _firestore.collection('clubs').snapshots();
  }

  // Obtener las postulaciones del estudiante autenticado.
  Stream<QuerySnapshot<Map<String, dynamic>>> getMyApplicationsStream() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('No hay una sesión activa.');
    }

    return _firestore
        .collection('applications')
        .where('studentUid', isEqualTo: user.uid)
        .snapshots();
  }

  // Registrar una postulación sin documento adjunto.
  Future<void> submitApplication({
    required String clubId,
    required String fullName,
    required String boleta,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Debes iniciar sesión para postularte.');
    }

    final applicationRef = _firestore.collection('applications').doc();

    try {
      await applicationRef.set({
        'studentUid': user.uid,
        'clubId': clubId,
        'fullName': fullName,
        'boleta': boleta,
        'storagePath': '',
        'documentName': '',
        'status': 'pendiente',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Error al enviar la postulación: $e');
    }
  }
}
