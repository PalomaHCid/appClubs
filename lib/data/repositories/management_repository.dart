
import '../../core/network/api_client.dart';

// Reutiliza el cliente autenticado de la aplicación.
class ManagementRepository {
  const ManagementRepository(this._api);

  final ApiClient _api;

  Future<List<Map<String, dynamic>>> _list(String path) async {
    final data = await _api.get<List<dynamic>>(path);
    return data.map((e) => e as Map<String, dynamic>).toList();
  }

  Future<List<Map<String, dynamic>>> clubs() =>
      _list('/clubs');

  Future<List<Map<String, dynamic>>> categories() =>
      _list('/categorias');

  Future<List<Map<String, dynamic>>> managers() =>
      _list('/responsables');

  Future<List<Map<String, dynamic>>> applications(String id) =>
      _list('/clubs/$id/postulaciones');

  Future<List<Map<String, dynamic>>> members(String id) =>
      _list('/clubs/$id/alumnos');

  Future<void> saveClub(
    String? id,
    Map<String, dynamic> data,
  ) async {
    if (id == null) {
      await _api.post<Map<String, dynamic>>(
        '/clubs',
        body: data,
      );
    } else {
      await _api.patch<Map<String, dynamic>>(
        '/clubs/$id',
        body: data,
      );
    }
  }

  // NUEVO: Eliminar un club.
  Future<void> deleteClub(String id) async {
    await _api.delete<Map<String, dynamic>>('/clubs/$id');
  }

  Future<void> registerManager(
    Map<String, dynamic> data,
  ) async {
    await _api.post<Map<String, dynamic>>(
      '/auth/registro/responsable',
      body: data,
    );
  }

  Future<void> review(
    String id,
    String action, {
    String? reason,
  }) async {
    await _api.patch<Map<String, dynamic>>(
      '/postulaciones/$id/$action',
      body: {if (reason != null) 'observacion': reason},
    );
  }
}
