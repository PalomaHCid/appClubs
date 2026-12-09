
import 'dart:typed_data';

import '../../core/network/api_client.dart';
import '../models/postulacion_model.dart';

class PostulacionesRepository {
  PostulacionesRepository(this._api);

  final ApiClient _api;

  /// Consultar las postulaciones del estudiante autenticado.
  Future<List<PostulacionModel>> fetchMine() async {
    final data = await _api.get<List<dynamic>>(
      '/postulaciones',
    );

    return data
        .map(
          (item) => PostulacionModel.fromApi(
            item as Map<String, dynamic>,
          ),
        )
        .toList(growable: false);
  }

  /// Consultar el detalle de una postulación.
  Future<PostulacionModel> fetchDetail(String id) async {
    final data = await _api.get<Map<String, dynamic>>(
      '/postulaciones/$id',
    );

    return PostulacionModel.fromApi(data);
  }

  /// Consultar los requisitos documentales activos de un club.
  Future<List<Map<String, dynamic>>> fetchRequirements(
    String clubId,
  ) async {
    final data = await _api.get<List<dynamic>>(
      '/postulaciones/requisitos/$clubId',
    );

    return data
        .map((item) => item as Map<String, dynamic>)
        .toList(growable: false);
  }

  /// Crear una postulación en estado BORRADOR.
  Future<PostulacionModel> createDraft(String clubId) async {
    final data = await _api.post<Map<String, dynamic>>(
      '/postulaciones',
      body: {
        'clubId': clubId,
      },
    );

    return PostulacionModel.fromApi(data);
  }

  /// Cargar un PDF asociado a un requisito documental.
  Future<Map<String, dynamic>> uploadDocument({
    required String applicationId,
    required String requirementId,
    required Uint8List bytes,
    required String filename,
  }) {
    return _api.postFile<Map<String, dynamic>>(
      '/postulaciones/$applicationId/documentos/$requirementId',
      field: 'documento',
      bytes: bytes,
      filename: filename,
    );
  }

  /// Descargar un documento privado.
  Future<Uint8List> downloadDocument({
    required String applicationId,
    required String documentId,
  }) {
    return _api.getPdf(
      '/postulaciones/$applicationId/documentos/$documentId',
    );
  }

  /// Enviar o reenviar una postulación al responsable.
  Future<PostulacionModel> sendApplication(String id) async {
    final data = await _api.post<Map<String, dynamic>>(
      '/postulaciones/$id/enviar',
    );

    return PostulacionModel.fromApi(data);
  }
}
