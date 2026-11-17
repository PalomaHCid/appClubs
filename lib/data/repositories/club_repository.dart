import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_collections.dart';
import '../models/club_model.dart';

/// Acceso a la colección de clubes.
class ClubRepository {
  ClubRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Clubes registrados, convertidos a [ClubModel] y actualizados en vivo.
  Stream<List<ClubModel>> watchClubs() {
    return _firestore
        .collection(FirestoreCollections.clubs)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ClubModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }
}
