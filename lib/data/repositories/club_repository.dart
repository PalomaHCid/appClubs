import '../../core/network/api_client.dart';

import '../local/club_database.dart';
import '../models/club_model.dart';
import '../models/my_club_model.dart';

/// Acceso remoto y local al catálogo de clubes.
class ClubRepository {
  ClubRepository(this._api, {ClubDatabase? database})
    : _database = database ?? ClubDatabase.instance;

  final ApiClient _api;
  final ClubDatabase _database;

  // ==========================================================
  // CATÁLOGO REMOTO
  // GET /api/clubs
  // ==========================================================

  Future<List<ClubModel>> fetchClubs() async {
    final data = await _api.get<List<dynamic>>('/clubs');

    return data
        .whereType<Map<String, dynamic>>()
        .map(ClubModel.fromApi)
        .toList(growable: false);
  }

  // ==========================================================
  // CATÁLOGO LOCAL — SQLITE
  // ==========================================================

  Future<void> saveCatalog(String uid, List<ClubModel> clubs) {
    return _database.replaceClubs(uid, clubs);
  }

  Future<List<ClubModel>> fetchCachedClubs(String uid) {
    return _database.readClubs(uid);
  }

  Future<ClubModel?> fetchCachedClub(String uid, String clubId) {
    return _database.readClub(uid, clubId);
  }

  Future<bool> hasCachedCatalog(String uid) {
    return _database.hasCache(uid);
  }

  Future<DateTime?> lastCatalogSync(String uid) {
    return _database.lastUpdated(uid);
  }

  Future<int> cachedClubsCount(String uid) {
    return _database.countClubs(uid);
  }

  Future<void> clearCachedCatalog(String uid) {
    return _database.clearUserCache(uid);
  }

  // ==========================================================
  // MIS CLUBES
  // GET /api/usuarios/me/clubs
  // Solo ESTUDIANTE.
  // ==========================================================

  Future<List<MyClubModel>> fetchMyClubs({String? search}) async {
    final query = search?.trim();

    final data = await _api.get<List<dynamic>>(
      '/usuarios/me/clubs',
      query: {if (query != null && query.isNotEmpty) 'q': query},
    );

    return data
        .whereType<Map<String, dynamic>>()
        .map(MyClubModel.fromApi)
        .toList(growable: false);
  }

  // ==========================================================
  // DARSE DE BAJA DE UN CLUB
  // DELETE /api/clubs/:clubId/inscripcion
  // Solo ESTUDIANTE.
  // ==========================================================

  Future<void> leaveClub(String clubId) async {
    await _api.delete<Map<String, dynamic>>('/clubs/$clubId/inscripcion');
  }
}
