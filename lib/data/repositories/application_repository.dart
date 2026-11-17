import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_collections.dart';
import '../models/application_model.dart';

/// Acceso a la colección de postulaciones.
class ApplicationRepository {
  ApplicationRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _applications =>
      _firestore.collection(FirestoreCollections.applications);

  /// Postulaciones del estudiante, de la más reciente a la más antigua.
  Stream<List<ApplicationModel>> watchStudentApplications(String studentUid) {
    return _applications
        .where('studentUid', isEqualTo: studentUid)
        .snapshots()
        .map((snapshot) {
      final applications = snapshot.docs
          .map((doc) => ApplicationModel.fromMap(doc.id, doc.data()))
          .toList();

      applications.sort((a, b) {
        final timeA = a.createdAt?.millisecondsSinceEpoch ?? 0;
        final timeB = b.createdAt?.millisecondsSinceEpoch ?? 0;
        return timeB.compareTo(timeA);
      });

      return applications;
    });
  }

  /// Registra una postulación sin documento adjunto.
  Future<void> submitApplication({
    required String studentUid,
    required String clubId,
    required String fullName,
    required String boleta,
  }) {
    final application = ApplicationModel(
      id: '',
      studentUid: studentUid,
      clubId: clubId,
      fullName: fullName,
      boleta: boleta,
    );

    return _applications.doc().set(application.toCreateMap());
  }
}
