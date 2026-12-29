import 'package:flutter/material.dart';

class AppIcons {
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

  static IconData fromKey(String key) {
    return iconMap[key] ?? Icons.folder_special_rounded;
  }

  static Color colorFromHex(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final value = int.tryParse('FF$cleaned', radix: 16);
      if (value != null) return Color(value);
    }
    return const Color(0xFF6C63FF);
  }
}
