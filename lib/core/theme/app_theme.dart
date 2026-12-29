/// Sistema de diseño y configuración visual global (Material 3) de **Memorix**.
library;

import 'package:flutter/material.dart';

/// Definición centralizada de colores y tema Material 3 para **Memorix**.
///
/// Mantiene coherencia visual entre móvil, escritorio y web con paleta
/// índigo suave, verde menta de acierto y superficies limpias con borde sutil.
class AppTheme {
  /// Color principal de marca (índigo vibrante).
  static const Color primary = Color(0xFF6C63FF);

  /// Variante oscura del color principal para gradientes y énfasis.
  static const Color primaryDark = Color(0xFF5149D9);

  /// Color de acento para aciertos, progreso positivo y logros.
  static const Color accentMint = Color(0xFF10B981);

  /// Fondo general suave de las pantallas claras.
  static const Color background = Color(0xFFF4F7FB);

  /// Color de tarjetas, paneles y barras de navegación.
  static const Color surface = Color(0xFFFFFFFF);

  /// Color de texto principal de alto contraste.
  static const Color textPrimary = Color(0xFF172033);

  /// Color de texto secundario, etiquetas y descripciones.
  static const Color textMuted = Color(0xFF6D7890);

  /// Color sutil para bordes de tarjetas, divisores e inputs.
  static const Color border = Color(0xFFE4E9F2);

  /// Construye y devuelve el [ThemeData] claro basado en Material 3.
  static ThemeData light() {
    // Esquema de colores generado desde la semilla índigo con verde menta secundario.
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
      primary: primary,
      secondary: accentMint,
      surface: surface,
    );

    // Configuramos tarjetas sin elevación agresiva, bordes suaves y botones redondeados.
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 1.8),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: border),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: primary.withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primary : textMuted,
          );
        }),
      ),
    );
  }
}
