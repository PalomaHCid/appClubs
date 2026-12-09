import 'dart:typed_data';

import '../../core/network/api_client.dart';
import '../models/postulacion_model.dart';

class ManagementRepository {
  const ManagementRepository(this._api);

  final ApiClient _api;

  Future<List<Map<String, dynamic>>> _list(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final data = await _api.get<List<dynamic>>(path, query: query);

    return data.map((e) => e as Map<String, dynamic>).toList(growable: false);
  }

  // ==========================================
  // CLUBES, CATEGORÍAS Y RESPONSABLES
  // ==========================================

  Future<List<Map<String, dynamic>>> clubs() => _list('/clubs');

  Future<List<Map<String, dynamic>>> categories() => _list('/categorias');

  Future<List<Map<String, dynamic>>> managers() => _list('/responsables');

  Future<List<Map<String, dynamic>>> members(String id) =>
      _list('/clubs/$id/alumnos');

  Future<void> removeMember(String clubId, String memberId) async {
    await _api.delete<Map<String, dynamic>>('/clubs/$clubId/alumnos/$memberId');
  }

  Future<void> saveClub(String? id, Map<String, dynamic> data) async {
    if (id == null) {
      await _api.post<Map<String, dynamic>>('/clubs', body: data);
    } else {
      await _api.patch<Map<String, dynamic>>('/clubs/$id', body: data);
    }
  }

  Future<void> deleteClub(String id) async {
    await _api.delete<Map<String, dynamic>>('/clubs/$id');
  }

  Future<void> updateManager(String id, Map<String, dynamic> data) async {
    await _api.patch<Map<String, dynamic>>('/responsables/$id', body: data);
  }

  Future<void> registerManager(Map<String, dynamic> data) async {
    await _api.post<Map<String, dynamic>>(
      '/auth/registro/responsable',
      body: data,
    );
  }

  // ==========================================
  // REQUISITOS DOCUMENTALES
  // ==========================================

  Future<List<Map<String, dynamic>>> requirements(
    String clubId, {
    bool includeInactive = true,
  }) {
    return _list(
      '/postulaciones/requisitos/$clubId',
      query: {'incluirInactivos': includeInactive},
    );
  }

  Future<Map<String, dynamic>> createRequirement({
    required String clubId,
    required String name,
    required String description,
    required bool requiredDocument,
  }) {
    return _api.post<Map<String, dynamic>>(
      '/postulaciones/requisitos/$clubId',
      body: {
        'nombre': name.trim(),
        'descripcion': description.trim(),
        'obligatorio': requiredDocument,
      },
    );
  }

  Future<Map<String, dynamic>> updateRequirement({
    required String clubId,
    required String requirementId,
    required Map<String, dynamic> changes,
  }) {
    return _api.patch<Map<String, dynamic>>(
      '/postulaciones/requisitos/$clubId/$requirementId',
      body: changes,
    );
  }

  Future<void> setRequirementActive({
    required String clubId,
    required String requirementId,
    required bool active,
  }) async {
    await updateRequirement(
      clubId: clubId,
      requirementId: requirementId,
      changes: {'activo': active},
    );
  }

  // ==========================================
  // POSTULACIONES
  // ==========================================

  Future<List<Map<String, dynamic>>> applications(String clubId) async {
    final data = await _list('/postulaciones');

    return data
        .where((item) => item['clubId'] == clubId)
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> applicationDetail(String applicationId) {
    return _api.get<Map<String, dynamic>>('/postulaciones/$applicationId');
  }

  // ==========================================
  // DOCUMENTOS Y REVISIONES
  // ==========================================

  Future<Uint8List> downloadDocument({
    required String applicationId,
    required String documentId,
  }) {
    return _api.getPdf('/postulaciones/$applicationId/documentos/$documentId');
  }

  Future<Map<String, dynamic>> reviewDocument({
    required String applicationId,
    required String documentId,
    required String status,
    String? observation,
  }) {
    final text = observation?.trim();

    return _api.post<Map<String, dynamic>>(
      '/postulaciones/$applicationId/revisar/$documentId',
      body: {
        'estado': status,
        if (text != null && text.isNotEmpty) 'observacion': text,
      },
    );
  }

  Future<PostulacionModel> saveObservation({
    required String applicationId,
    required String observation,
  }) async {
    final data = await _api.patch<Map<String, dynamic>>(
      '/postulaciones/$applicationId/observacion',
      body: {'observacion': observation.trim()},
    );

    return PostulacionModel.fromApi(data);
  }

  Future<PostulacionModel> resolveApplication({
    required String applicationId,
    required String status,
    String? observation,
  }) async {
    final text = observation?.trim();

    final data = await _api.post<Map<String, dynamic>>(
      '/postulaciones/$applicationId/resolver',
      body: {
        'estado': status,
        if (text != null && text.isNotEmpty) 'observacion': text,
      },
    );

    return PostulacionModel.fromApi(data);
  }

  // Compatibilidad temporal con la pantalla anterior.
  // Se eliminará cuando se sustituya ManagerScreen.

  Future<void> review(String id, String action, {String? reason}) async {
    final status = switch (action) {
      'aprobar' => 'APROBADA',
      'rechazar' => 'RECHAZADA',
      'correccion' => 'CORRECCION',
      _ => throw UnsupportedError('La acción pertenece al flujo anterior.'),
    };

    await resolveApplication(
      applicationId: id,
      status: status,
      observation: reason,
    );
  }
}
