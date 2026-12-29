/// Mapeo portable entre claves de texto JSON e iconos/colores de Flutter.
library;

import 'package:flutter/material.dart';

/// Utilidades para mapear claves de texto JSON a iconos Material y colores HEX.
///
/// Permite guardar la apariencia de cada temática en JSON de forma portable
/// sin acoplar los archivos de datos a identificadores internos de Flutter.
class AppIcons {
  /// Diccionario de claves de icono soportadas para las temáticas.
  static const Map<String, IconData> iconMap = {
    'language': Icons.translate_rounded,
    'devices': Icons.devices_rounded,
    'shield': Icons.shield_outlined,
    'code': Icons.code_rounded,
    'terminal': Icons.terminal_rounded,
    'school': Icons.school_rounded,
    'psychology': Icons.psychology_rounded,
    'science': Icons.science_outlined,
    'book': Icons.menu_book_rounded,
    'star': Icons.auto_awesome_rounded,
  };

  /// Paleta predefinida de colores HEX seleccionables al crear una temática.
  static const List<String> colorPaletteHex = [
    '#6C63FF',
    '#0284C7',
    '#059669',
    '#D97706',
    '#DC2626',
    '#7C3AED',
    '#DB2777',
    '#0F766E',
  ];

  /// Resuelve un [IconData] a partir de su [key] en JSON.
  static IconData fromKey(String key) {
    return iconMap[key] ?? Icons.folder_special_rounded;
  }

  /// Convierte una cadena hexadecimal `#RRGGBB` en [Color].
  /// Devuelve índigo por defecto si la cadena no es válida.
  static Color colorFromHex(String hex) {
    // Eliminamos el prefijo '#' y espacios para parsear los 6 dígitos RGB con opacidad FF.
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final value = int.tryParse('FF$cleaned', radix: 16);
      if (value != null) return Color(value);
    }
    // Color índigo por defecto ante valores malformados.
    return const Color(0xFF6C63FF);
  }
}
