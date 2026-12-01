import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';

/// Muestra un error de la API como SnackBar (mensaje + detalles).
///
/// Acepta cualquier error: si no es [ApiException] se usa un mensaje genérico.
void showApiErrorSnackBar(BuildContext context, Object error) {
  showApiErrorWithMessenger(ScaffoldMessenger.of(context), error);
}

/// Igual que [showApiErrorSnackBar], pero con un [ScaffoldMessengerState]
/// obtenido antes de un `await` (cuando el widget puede desmontarse).
void showApiErrorWithMessenger(
  ScaffoldMessengerState messenger,
  Object error,
) {
  final apiError = ApiException.from(error);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(apiError.fullMessage),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// Recuadro para mostrar un error de la API dentro de un formulario.
///
/// Muestra `error.message` y, debajo, la lista de `error.details`.
class ApiErrorView extends StatelessWidget {
  const ApiErrorView({super.key, required this.error});

  final ApiException error;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              error.isConnectionError
                  ? Icons.wifi_off_rounded
                  : Icons.error_outline,
              color: colors.onErrorContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    error.message,
                    style: TextStyle(
                      color: colors.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  for (final detail in error.details)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '• $detail',
                        style: TextStyle(color: colors.onErrorContainer),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
