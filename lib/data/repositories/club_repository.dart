import '../models/club_model.dart';

/// Contrato de acceso a los clubes.
abstract class ClubRepository {
  /// Clubes registrados; emite de nuevo cuando la lista cambia.
  Stream<List<ClubModel>> watchClubs();
}
