/// Tipo de falla de una petición a la API.
enum ApiErrorType {
  /// El servidor respondió con un error (`{ ok: false, error: {...} }`).
  server,

  /// No se pudo conectar (sin internet, API apagada o URL incorrecta).
  network,

  /// La API tardó más de lo permitido.
  timeout,

  /// La respuesta no tiene el formato esperado.
  invalidResponse,

  /// Cualquier otro error inesperado.
  unknown,
}

/// Error de una petición a la API, listo para mostrarse en pantalla.
///
/// Respeta el formato de error del back:
/// ```json
/// { "ok": false, "error": { "message": "Datos inválidos", "details": ["..."] } }
/// ```
class ApiException implements Exception {
  const ApiException({
    required this.type,
    required this.message,
    this.statusCode,
    this.details = const [],
  });

  /// Construye la excepción a partir del cuerpo de error que envía el back.
  /// Si el cuerpo no trae `error.message`, usa un mensaje según el código HTTP.
  factory ApiException.fromResponse(int statusCode, Object? body) {
    String? message;
    var details = const <String>[];

    if (body is Map<String, dynamic>) {
      final error = body['error'];
      if (error is Map<String, dynamic>) {
        final rawMessage = error['message'];
        if (rawMessage is String && rawMessage.trim().isNotEmpty) {
          message = rawMessage;
        }

        final rawDetails = error['details'];
        if (rawDetails is List) {
          details = rawDetails
              .map((detail) => detail.toString())
              .where((detail) => detail.trim().isNotEmpty)
              .toList(growable: false);
        }
      }
    }

    return ApiException(
      type: ApiErrorType.server,
      statusCode: statusCode,
      message: message ?? _defaultMessageFor(statusCode),
      details: details,
    );
  }

  const ApiException.network()
      : this(
          type: ApiErrorType.network,
          message: 'No se pudo conectar con el servidor. '
              'Revisa tu conexión e intenta de nuevo.',
        );

  const ApiException.timeout()
      : this(
          type: ApiErrorType.timeout,
          message: 'El servidor tardó demasiado en responder. '
              'Intenta de nuevo.',
        );

  const ApiException.invalidResponse([int? statusCode])
      : this(
          type: ApiErrorType.invalidResponse,
          statusCode: statusCode,
          message: 'El servidor envió una respuesta inesperada.',
        );

  /// Convierte cualquier error en [ApiException] para que la UI siempre
  /// tenga un mensaje que mostrar.
  factory ApiException.from(Object error) {
    if (error is ApiException) return error;
    return const ApiException(
      type: ApiErrorType.unknown,
      message: 'Ocurrió un error inesperado. Intenta de nuevo.',
    );
  }

  final ApiErrorType type;

  /// Código HTTP; `null` si la petición no llegó al servidor.
  final int? statusCode;

  /// Mensaje principal (`error.message` del back).
  final String message;

  /// Errores puntuales (`error.details` del back), p. ej. uno por campo.
  final List<String> details;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;
  bool get isConnectionError =>
      type == ApiErrorType.network || type == ApiErrorType.timeout;

  /// Mensaje y detalles en un solo texto (útil para un SnackBar).
  String get fullMessage =>
      details.isEmpty ? message : '$message\n• ${details.join('\n• ')}';

  static String _defaultMessageFor(int statusCode) {
    return switch (statusCode) {
      400 => 'La solicitud no es válida.',
      401 => 'Tu sesión expiró, inicia sesión de nuevo.',
      403 => 'No tienes permiso para realizar esta acción.',
      404 => 'No se encontró lo que buscabas.',
      409 => 'Hay un conflicto con los datos enviados.',
      429 => 'Demasiados intentos, espera un momento.',
      >= 500 => 'El servidor tuvo un problema. Intenta más tarde.',
      _ => 'No se pudo completar la solicitud (código $statusCode).',
    };
  }

  @override
  String toString() =>
      'ApiException(${statusCode ?? type.name}): $fullMessage';
}
