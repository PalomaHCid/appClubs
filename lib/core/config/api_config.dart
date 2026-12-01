import 'package:flutter/foundation.dart';

import '.env.dart';

/// Configuración de la conexión con la API, calculada a partir de [Env].
abstract final class ApiConfig {
  /// URL base de la API (incluye `/api`).
  ///
  /// Usa [Env.apiBaseUrl] si está definida; si no, la elige según la
  /// plataforma: el emulador de Android ve la PC en `10.0.2.2` y el resto
  /// (web, escritorio, simulador de iOS) en `localhost`.
  static String get baseUrl {
    final custom = Env.apiBaseUrl;
    if (custom != null && custom.trim().isNotEmpty) return custom.trim();

    // final isAndroid =
    //     !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final host = 'localhost';
    return 'http://$host:${Env.apiPort}/api';
  }

  static Duration get timeout => Env.apiTimeout;
}
