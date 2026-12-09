import '../../core/network/api_client.dart';
import '../models/anuncio_model.dart';

/// Imagen elegida por el usuario para un anuncio (JPG, PNG o WEBP, máx. 2 MB).
class AnuncioImage {
  const AnuncioImage({required this.bytes, required this.filename});

  final List<int> bytes;
  final String filename;
}

/// Anuncios de los clubs. Usa el cliente autenticado de la app.
///
/// Sin imagen las peticiones van en JSON; con imagen van en
/// `multipart/form-data` con el archivo en el campo `imagen`.
class AnunciosRepository {
  const AnunciosRepository(this._api);

  final ApiClient _api;

  static const int maxImageBytes = 2 * 1024 * 1024;

  /// `GET /clubs/:clubId/anuncios`, del más reciente al más antiguo.
  /// Con [onlyActive] en `true` solo trae los vigentes.
  Future<List<AnuncioModel>> fetchByClub(
    String clubId, {
    bool? onlyActive,
  }) async {
    final data = await _api.get<List<dynamic>>(
      '/clubs/$clubId/anuncios',
      query: {'vigentes': ?onlyActive},
    );
    return data
        .map((item) => AnuncioModel.fromApi(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// `POST /clubs/:clubId/anuncios` (solo el responsable del club).
  Future<AnuncioModel> create(
    String clubId,
    Map<String, Object?> data, {
    AnuncioImage? image,
  }) async {
    final path = '/clubs/$clubId/anuncios';
    final result = image == null
        ? await _api.post<Map<String, dynamic>>(path, body: data)
        : await _api.sendFile<Map<String, dynamic>>(
            'POST', path,
            field: 'imagen',
            bytes: image.bytes,
            filename: image.filename,
            fields: data,
          );
    return AnuncioModel.fromApi(result);
  }

  /// `PATCH /anuncios/:id`. [image] reemplaza la imagen actual y
  /// [removeImage] la borra; no se pueden mandar los dos.
  Future<AnuncioModel> update(
    String id,
    Map<String, Object?> data, {
    AnuncioImage? image,
    bool removeImage = false,
  }) async {
    final path = '/anuncios/$id';
    if (image == null) {
      final result = await _api.patch<Map<String, dynamic>>(
        path,
        body: {...data, if (removeImage) 'quitarImagen': true},
      );
      return AnuncioModel.fromApi(result);
    }

    // En form-data no existe null: "" es lo que el back usa para quitar
    // fechaEvento, lugar o expiraEn.
    final result = await _api.sendFile<Map<String, dynamic>>(
      'PATCH', path,
      field: 'imagen',
      bytes: image.bytes,
      filename: image.filename,
      fields: data.map((key, value) => MapEntry(key, value ?? '')),
    );
    return AnuncioModel.fromApi(result);
  }

  /// `DELETE /anuncios/:id`. Borra también la imagen del almacenamiento.
  Future<void> delete(String id) async {
    await _api.delete<Object?>('/anuncios/$id');
  }
}
