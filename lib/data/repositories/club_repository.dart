
import '../../core/network/api_client.dart';

import '../models/club_model.dart';
import '../models/my_club_model.dart';

/// Acceso a los clubes de la API.
///
/// Incluye catálogo general, consulta de inscripciones,
/// inscripción personal y baja de clubes.
class ClubRepository {
  ClubRepository(this._api);

  final ApiClient _api;

  // ==========================================================
  // CATÁLOGO GENERAL DE CLUBES
  // GET /api/clubs
  // ==========================================================

  Future<List<ClubModel>> fetchClubs() async {
    final data = await _api.get<List<dynamic>>(
      '/clubs',
    );

    return data
        .whereType<Map<String, dynamic>>()
        .map(ClubModel.fromApi)
        .toList(growable: false);
  }

  // ==========================================================
  // MIS CLUBES
  // GET /api/usuarios/me/clubs
  // Solo ESTUDIANTE.
  // ==========================================================

  Future<List<MyClubModel>> fetchMyClubs({
    String? search,
  }) async {
    final query = search?.trim();

    final data = await _api.get<List<dynamic>>(
      '/usuarios/me/clubs',

      query: {
        if (query != null && query.isNotEmpty)
          'q': query,
      },
    );

    return data
        .whereType<Map<String, dynamic>>()
        .map(MyClubModel.fromApi)
        .toList(growable: false);
  }

  // ==========================================================
  // INSCRIBIRSE A UN CLUB
  // POST /api/clubs/:clubId/inscripcion
  // Solo ESTUDIANTE.
  // ==========================================================

  Future<void> enrollInClub(String clubId) async {
    await _api.post<Map<String, dynamic>>(
      '/clubs/$clubId/inscripcion',
    );
  }

  // ==========================================================
  // DARSE DE BAJA DE UN CLUB
  // DELETE /api/clubs/:clubId/inscripcion
  // Solo ESTUDIANTE.
  // ==========================================================

  Future<void> leaveClub(String clubId) async {
    await _api.delete<Map<String, dynamic>>(
      '/clubs/$clubId/inscripcion',
    );
  }
}
