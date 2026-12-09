import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_exception.dart';

/// Devuelve el token guardado, o `null` si no hay sesión.
typedef TokenProvider = Future<String?> Function();

/// Cliente HTTP único para hablar con la API.
///
/// - Arma la URL con [ApiConfig.baseUrl].
/// - Envía y recibe JSON.
/// - Agrega `Authorization: Bearer <token>` cuando `auth` es `true`.
/// - Desempaqueta `{ ok: true, data }` y devuelve solo `data`.
/// - Convierte cualquier falla en [ApiException].
///
/// Uso desde un repositorio:
/// ```dart
/// final data = await api.post<Map<String, dynamic>>(
///   '/auth/login',
///   body: {'correoPersonal': correo, 'password': password},
///   auth: false,
/// );
/// ```
class ApiClient {
  ApiClient({
    this._tokenProvider,
    http.Client? httpClient,
    String? baseUrl,
    Duration? timeout,
  })  : _http = httpClient ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConfig.baseUrl,
        _timeout = timeout ?? ApiConfig.timeout;

  final TokenProvider? _tokenProvider;
  final http.Client _http;
  final String _baseUrl;
  final Duration _timeout;

  final _unauthorizedController = StreamController<ApiException>.broadcast();

  /// Emite cuando una petición **con token** responde 401
  /// (token vencido, sesión reemplazada o cuenta desactivada).
  /// La sesión debe escucharlo para borrar el token y mandar al login.
  Stream<ApiException> get unauthorizedEvents =>
      _unauthorizedController.stream;

  Future<T> get<T>(
    String path, {
    Map<String, dynamic>? query,
    bool auth = true,
  }) =>
      _send<T>('GET', path, query: query, auth: auth);

  Future<T> post<T>(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool auth = true,
  }) =>
      _send<T>('POST', path, body: body, query: query, auth: auth);

  Future<T> patch<T>(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool auth = true,
  }) =>
      _send<T>('PATCH', path, body: body, query: query, auth: auth);

  Future<T> put<T>(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool auth = true,
  }) =>
      _send<T>('PUT', path, body: body, query: query, auth: auth);

  Future<T> delete<T>(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool auth = true,
  }) =>
      _send<T>('DELETE', path, body: body, query: query, auth: auth);

  /// Envía un archivo multipart conservando el manejo de sesión y errores.
  Future<T> putFile<T>(String path, {
    required String field,
    required List<int> bytes,
    required String filename,
  }) =>
      sendFile<T>('PUT', path, field: field, bytes: bytes, filename: filename);

  /// Petición `multipart/form-data` con un archivo y campos de texto.
  ///
  /// [method] es `POST`, `PUT` o `PATCH`. En form-data todos los campos
  /// viajan como texto; los valores `null` se omiten.
  Future<T> sendFile<T>(
    String method,
    String path, {
    required String field,
    required List<int> bytes,
    required String filename,
    Map<String, Object?> fields = const {},
  }) {
    final request = http.MultipartRequest(method, _buildUri(path, null))
      ..headers['Accept'] = 'application/json'
      ..files.add(http.MultipartFile.fromBytes(field, bytes, filename: filename));
    fields.forEach((key, value) {
      if (value != null) request.fields[key] = value.toString();
    });
    return _execute<T>(request, auth: true);
  }

  Future<T> _send<T>(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    required bool auth,
  }) async {
    final request = http.Request(method, _buildUri(path, query))
      ..headers['Accept'] = 'application/json';

    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }

    return _execute<T>(request, auth: auth);
  }

  Future<T> _execute<T>(http.BaseRequest request, {required bool auth}) async {
    var sentToken = false;
    if (auth) {
      final token = await _tokenProvider?.call();
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
        sentToken = true;
      }
    }

    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException.timeout();
    } on http.ClientException {
      throw const ApiException.network();
    }

    final decoded = _decodeBody(response);
    final status = response.statusCode;

    if (status < 200 || status >= 300) {
      final error = ApiException.fromResponse(status, decoded);
      if (error.isUnauthorized && sentToken) {
        _unauthorizedController.add(error);
      }
      throw error;
    }

    // Respuesta exitosa: el back envía { ok: true, data: ... }.
    final data = decoded is Map<String, dynamic> && decoded.containsKey('data')
        ? decoded['data']
        : decoded;

    if (data is T) return data;
    throw ApiException.invalidResponse(status);
  }

  Uri _buildUri(String path, Map<String, dynamic>? query) {
    final base = _baseUrl.endsWith('/')
        ? _baseUrl.substring(0, _baseUrl.length - 1)
        : _baseUrl;
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$base$normalizedPath');

    if (query == null || query.isEmpty) return uri;

    final params = <String, String>{
      for (final entry in query.entries)
        if (entry.value != null) entry.key: entry.value.toString(),
    };
    return uri.replace(queryParameters: params);
  }

  Object? _decodeBody(http.Response response) {
    final text = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (text.trim().isEmpty) return null;

    try {
      return jsonDecode(text);
    } on FormatException {
      final status = response.statusCode;
      // Un error sin JSON (p. ej. un proxy) se reporta con el mensaje
      // genérico de su código; un éxito sin JSON es una respuesta inválida.
      if (status >= 200 && status < 300) {
        throw ApiException.invalidResponse(status);
      }
      return null;
    }
  }

  void dispose() {
    _unauthorizedController.close();
    _http.close();
  }
}
