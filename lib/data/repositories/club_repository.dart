import '../../core/network/api_client.dart';
import '../models/club_model.dart';

/// Acceso a los clubes de la API.
class ClubRepository {
  ClubRepository(this._api);

  final ApiClient _api;

  /// `GET /clubs`, ordenados por nombre. Lanza `ApiException` si falla.
  Future<List<ClubModel>> fetchClubs() async {
    final data = await _api.get<List<dynamic>>('/clubs');
    return data
        .whereType<Map<String, dynamic>>()
        .map(ClubModel.fromApi)
        .toList(growable: false);
  }
}
