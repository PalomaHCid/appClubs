
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Obtener los clubes registrados en Firestore.
  Stream<QuerySnapshot<Map<String, dynamic>>> getClubsStream() {
    return _firestore.collection('clubs').snapshots();
  }

  // Subir un documento y registrar la postulación.
  // Uint8List permite trabajar tanto en Chrome como en Android.
  Future<void> submitApplication({
    required String clubId,
    required String fullName,
    required String boleta,
    required Uint8List documentBytes,
    required String fileName,
    required String contentType,
  }) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      final safeFileName = fileName.replaceAll(
        RegExp(r'[^a-zA-Z0-9._-]'),
        '_',
      );

      final storagePath =
        'documents/$clubId/${boleta}_${timestamp}_$safeFileName';

      final Reference ref = _storage.ref().child(storagePath);

      // Subir los bytes del archivo a Firebase Storage.
      final metadata = SettableMetadata(
        contentType: contentType,
      );

      final UploadTask uploadTask = ref.putData(
        documentBytes,
        metadata,
      );

      final TaskSnapshot snapshot = await uploadTask;

      final downloadUrl = await snapshot.ref.getDownloadURL();

      // Registrar la postulación en Firestore.
      await _firestore.collection('applications').add({
        'clubId': clubId,
        'fullName': fullName,
        'boleta': boleta,
        'documentUrl': downloadUrl,
        'documentName': safeFileName,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Error al enviar la postulación: $e');
    }
  }
}
