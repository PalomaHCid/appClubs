/// Datos que viajan entre las pantallas de recuperación de contraseña.
///
/// Se pasan con `extra` de go_router (no en la URL) para no exponer el
/// correo ni el código. Si se pierden (p. ej. al recargar en web), las
/// rutas regresan al inicio del flujo.
class PasswordResetArgs {
  const PasswordResetArgs({required this.email, this.code});

  final String email;

  /// Código ya verificado; solo lo usa la pantalla de nueva contraseña.
  final String? code;
}
