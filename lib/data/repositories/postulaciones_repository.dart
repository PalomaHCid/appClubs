import '../../core/network/api_client.dart';
import '../models/postulacion_model.dart';

class PostulacionesRepository {
  PostulacionesRepository(this._api);
  final ApiClient _api;

  Future<List<PostulacionModel>> fetchMine() async {
    final data = await _api.get<List<dynamic>>('/usuarios/me/postulaciones');
    return data.map((item) => PostulacionModel.fromApi(
      item as Map<String, dynamic>,
    )).toList(growable: false);
  }

  Future<PostulacionModel> submit(String clubId, String observation) async {
    final data = await _api.post<Map<String, dynamic>>(
      '/clubs/$clubId/postulaciones',
      body: {if (observation.trim().isNotEmpty) 'observacion': observation.trim()},
    );
    return PostulacionModel.fromApi(data);
  }
}
