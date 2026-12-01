// ignore_for_file: file_names

/// PLANTILLA de configuración local.
///
/// Cópiala como `lib/core/config/.env.dart` (ese archivo NO se sube a Git)
/// y ajusta los valores a tu máquina.
abstract final class Env {
  /// URL base de la API, incluyendo `/api`.
  ///
  /// Déjala en `null` para elegirla automáticamente (ver `ApiConfig`):
  /// - Emulador de Android: `http://10.0.2.2:<apiPort>/api`
  /// - Web, Windows o simulador de iOS: `http://localhost:<apiPort>/api`
  ///
  /// Escríbela solo para un celular físico (misma red Wi-Fi), p. ej.
  /// `'http://192.168.1.50:3001/api'`, o para apuntar a un servidor remoto.
  static const String? apiBaseUrl = null;

  /// Puerto de la API local (docker compose).
  static const int apiPort = 3001;

  /// Tiempo máximo de espera por petición.
  static const Duration apiTimeout = Duration(seconds: 15);
}
