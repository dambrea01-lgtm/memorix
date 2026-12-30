/// Mapeo portable de los **30 sprites creativos** de colores e iconos de **Memorix**.
library;

import 'package:flutter/material.dart';

/// Definición visual de un sprite creativo seleccionable para una asignatura.
class SubjectSpriteSpec {
  /// Crea un sprite con su [key] JSON, etiqueta, icono y pareja de colores.
  const SubjectSpriteSpec({
    required this.key,
    required this.label,
    required this.icon,
    required this.defaultColorHex,
    required this.secondaryColorHex,
  });

  /// Clave persistida en el campo `"icon"` del JSON de la asignatura.
  final String key;

  /// Nombre descriptivo en español para el selector visual.
  final String label;

  /// Pictograma principal del sprite.
  final IconData icon;

  /// Color principal sugerido en formato `#RRGGBB`.
  final String defaultColorHex;

  /// Color secundario para el degradado creativo del sprite.
  final String secondaryColorHex;
}

/// Catálogo de **30 sprites creativos generales de colores** y utilidades HEX.
///
/// Permite identificar visualmente cada asignatura de un vistazo incluso cuando
/// el usuario acumula decenas de temáticas en su perfil.
class AppIcons {
  /// Lista ordenada de los **30 sprites creativos** disponibles para asignaturas.
  static const List<SubjectSpriteSpec> sprites = [
    SubjectSpriteSpec(key: 'planet', label: 'Astronomía', icon: Icons.public_rounded, defaultColorHex: '#4F46E5', secondaryColorHex: '#06B6D4'),
    SubjectSpriteSpec(key: 'leaf', label: 'Botánica', icon: Icons.eco_rounded, defaultColorHex: '#16A34A', secondaryColorHex: '#4ADE80'),
    SubjectSpriteSpec(key: 'laptop', label: 'Informática', icon: Icons.laptop_mac_rounded, defaultColorHex: '#0284C7', secondaryColorHex: '#38BDF8'),
    SubjectSpriteSpec(key: 'chef_hat', label: 'Cocina', icon: Icons.restaurant_rounded, defaultColorHex: '#EA580C', secondaryColorHex: '#FBBF24'),
    SubjectSpriteSpec(key: 'star', label: 'Destacado', icon: Icons.auto_awesome_rounded, defaultColorHex: '#6C63FF', secondaryColorHex: '#A855F7'),
    SubjectSpriteSpec(key: 'language', label: 'Idiomas', icon: Icons.translate_rounded, defaultColorHex: '#7C3AED', secondaryColorHex: '#EC4899'),
    SubjectSpriteSpec(key: 'science', label: 'Química', icon: Icons.science_rounded, defaultColorHex: '#059669', secondaryColorHex: '#2DD4BF'),
    SubjectSpriteSpec(key: 'math', label: 'Matemáticas', icon: Icons.calculate_rounded, defaultColorHex: '#2563EB', secondaryColorHex: '#60A5FA'),
    SubjectSpriteSpec(key: 'history', label: 'Historia', icon: Icons.account_balance_rounded, defaultColorHex: '#B45309', secondaryColorHex: '#F59E0B'),
    SubjectSpriteSpec(key: 'music', label: 'Música', icon: Icons.music_note_rounded, defaultColorHex: '#DB2777', secondaryColorHex: '#F472B6'),
    SubjectSpriteSpec(key: 'art', label: 'Arte', icon: Icons.palette_rounded, defaultColorHex: '#E11D48', secondaryColorHex: '#FB7185'),
    SubjectSpriteSpec(key: 'medical', label: 'Salud', icon: Icons.medical_services_rounded, defaultColorHex: '#DC2626', secondaryColorHex: '#F87171'),
    SubjectSpriteSpec(key: 'geography', label: 'Geografía', icon: Icons.explore_rounded, defaultColorHex: '#0D9488', secondaryColorHex: '#34D399'),
    SubjectSpriteSpec(key: 'physics', label: 'Física', icon: Icons.bolt_rounded, defaultColorHex: '#CA8A04', secondaryColorHex: '#FDE047'),
    SubjectSpriteSpec(key: 'law', label: 'Derecho', icon: Icons.gavel_rounded, defaultColorHex: '#475569', secondaryColorHex: '#94A3B8'),
    SubjectSpriteSpec(key: 'economy', label: 'Economía', icon: Icons.trending_up_rounded, defaultColorHex: '#15803D', secondaryColorHex: '#22C55E'),
    SubjectSpriteSpec(key: 'psychology', label: 'Psicología', icon: Icons.psychology_rounded, defaultColorHex: '#9333EA', secondaryColorHex: '#C084FC'),
    SubjectSpriteSpec(key: 'sports', label: 'Deporte', icon: Icons.emoji_events_rounded, defaultColorHex: '#D97706', secondaryColorHex: '#FCD34D'),
    SubjectSpriteSpec(key: 'shield', label: 'Seguridad', icon: Icons.shield_rounded, defaultColorHex: '#0F766E', secondaryColorHex: '#14B8A6'),
    SubjectSpriteSpec(key: 'terminal', label: 'Sistemas', icon: Icons.terminal_rounded, defaultColorHex: '#1E293B', secondaryColorHex: '#64748B'),
    SubjectSpriteSpec(key: 'devices', label: 'Apps Móvil', icon: Icons.devices_rounded, defaultColorHex: '#0369A1', secondaryColorHex: '#0EA5E9'),
    SubjectSpriteSpec(key: 'book', label: 'Literatura', icon: Icons.menu_book_rounded, defaultColorHex: '#9A3412', secondaryColorHex: '#FB923C'),
    SubjectSpriteSpec(key: 'camera', label: 'Fotografía', icon: Icons.camera_alt_rounded, defaultColorHex: '#4338CA', secondaryColorHex: '#818CF8'),
    SubjectSpriteSpec(key: 'architecture', label: 'Diseño', icon: Icons.architecture_rounded, defaultColorHex: '#0F766E', secondaryColorHex: '#2DD4BF'),
    SubjectSpriteSpec(key: 'robotics', label: 'Robótica IA', icon: Icons.smart_toy_rounded, defaultColorHex: '#0891B2', secondaryColorHex: '#22D3EE'),
    SubjectSpriteSpec(key: 'nature', label: 'Ecología', icon: Icons.park_rounded, defaultColorHex: '#15803D', secondaryColorHex: '#86EFAC'),
    SubjectSpriteSpec(key: 'rocket', label: 'Ingeniería', icon: Icons.rocket_launch_rounded, defaultColorHex: '#6D28D9', secondaryColorHex: '#A78BFA'),
    SubjectSpriteSpec(key: 'puzzle', label: 'Lógica', icon: Icons.extension_rounded, defaultColorHex: '#BE185D', secondaryColorHex: '#F472B6'),
    SubjectSpriteSpec(key: 'business', label: 'Negocios', icon: Icons.work_rounded, defaultColorHex: '#334155', secondaryColorHex: '#6366F1'),
    SubjectSpriteSpec(key: 'school', label: 'Estudio', icon: Icons.school_rounded, defaultColorHex: '#4F46E5', secondaryColorHex: '#6C63FF'),
  ];

  /// Mapa rápido para resolver un [IconData] por clave (incluye alias heredados).
  static Map<String, IconData> get iconMap => {
        for (final s in sprites) s.key: s.icon,
        'code': Icons.code_rounded,
      };

  /// Paleta predefinida de colores HEX seleccionables al personalizar una asignatura.
  static const List<String> colorPaletteHex = [
    '#6C63FF',
    '#4F46E5',
    '#0284C7',
    '#0891B2',
    '#059669',
    '#16A34A',
    '#D97706',
    '#EA580C',
    '#DC2626',
    '#DB2777',
    '#7C3AED',
    '#334155',
  ];

  /// Busca la ficha completa de un sprite por [key] (con respaldo seguro).
  static SubjectSpriteSpec spriteForKey(String key) {
    final normalized = key.trim().toLowerCase();
    if (normalized == 'code') {
      return sprites.firstWhere((s) => s.key == 'laptop');
    }
    for (final spec in sprites) {
      if (spec.key == normalized) return spec;
    }
    return sprites.last;
  }

  /// Resuelve un [IconData] a partir de su [key] en JSON.
  static IconData fromKey(String key) => spriteForKey(key).icon;

  /// Convierte una cadena hexadecimal `#RRGGBB` en [Color].
  static Color colorFromHex(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final value = int.tryParse('FF$cleaned', radix: 16);
      if (value != null) return Color(value);
    }
    return const Color(0xFF6C63FF);
  }
}
