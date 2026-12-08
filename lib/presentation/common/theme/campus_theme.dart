
import 'package:flutter/material.dart';

/// Identidad visual de ClubHub — Campus Edition.
///
/// Centraliza los colores y estilos que se utilizarán
/// en las pantallas y componentes de la aplicación.
abstract final class CampusTheme {
  // ==========================================================
  // PALETA PRINCIPAL
  // ==========================================================

  static const Color blue = Color(0xFF193CC6);
  static const Color cream = Color(0xFFFFF1CF);
  static const Color paper = Color(0xFFFFFDF6);
  static const Color ink = Color(0xFF17213B);
  static const Color muted = Color(0xFF62636C);

  static const Color border = Color(0xFFCCCBC2);
  static const Color divider = Color(0xFFDDDCD4);

  static const Color softBackground = Color(0xFFEFEEE7);
  static const Color inactive = Color(0xFFD5D5CD);

  static const Color error = Color(0xFFBD3434);
  static const Color success = Color(0xFF18794E);

  // ==========================================================
  // TIPOGRAFÍA
  // ==========================================================

  static const TextStyle logo = TextStyle(
    color: blue,
    fontSize: 35,
    fontWeight: FontWeight.w900,
    letterSpacing: -2.5,
    height: 1,
  );

  static const TextStyle headline = TextStyle(
    color: ink,
    fontSize: 32,
    fontWeight: FontWeight.w900,
    letterSpacing: -1.4,
    height: 1.10,
  );

  static const TextStyle sectionTitle = TextStyle(
    color: ink,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.7,
  );

  static const TextStyle cardTitle = TextStyle(
    color: ink,
    fontSize: 18,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
  );

  static const TextStyle body = TextStyle(
    color: muted,
    fontSize: 14,
    height: 1.5,
  );

  static const TextStyle caption = TextStyle(
    color: muted,
    fontSize: 12,
    height: 1.4,
  );

  static const TextStyle editorialLabel = TextStyle(
    color: blue,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.2,
  );

  // ==========================================================
  // ESPACIADOS Y BORDES
  // ==========================================================

  static const double pagePadding = 24;
  static const double cardRadius = 16;
  static const double inputRadius = 11;
  static const double buttonRadius = 11;

  // ==========================================================
  // BOTÓN PRINCIPAL
  // ==========================================================

  static ButtonStyle get primaryButton {
    return ElevatedButton.styleFrom(
      backgroundColor: blue,
      foregroundColor: cream,
      disabledBackgroundColor: blue.withValues(alpha: 0.55),
      disabledForegroundColor: cream,
      elevation: 0,
      shadowColor: Colors.transparent,
      minimumSize: const Size(0, 54),
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 15,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(buttonRadius),
      ),
      textStyle: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  // ==========================================================
  // CAMPOS DE TEXTO
  // ==========================================================

  static InputDecoration inputDecoration({
    required String hint,
    IconData? icon,
    Widget? suffix,
  }) {
    final normalBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(inputRadius),
      borderSide: const BorderSide(color: border),
    );

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: muted,
        fontSize: 14,
      ),
      prefixIcon: icon == null
          ? null
          : Icon(icon, color: blue, size: 22),
      suffixIcon: suffix,
      filled: true,
      fillColor: paper,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),
      border: normalBorder,
      enabledBorder: normalBorder,
      disabledBorder: normalBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(inputRadius),
        borderSide: const BorderSide(
          color: blue,
          width: 1.6,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(inputRadius),
        borderSide: const BorderSide(color: error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(inputRadius),
        borderSide: const BorderSide(
          color: error,
          width: 1.5,
        ),
      ),
    );
  }
}
