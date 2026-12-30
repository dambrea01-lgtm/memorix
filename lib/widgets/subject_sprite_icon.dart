/// Widget creativo de sprite multicolor para representar cada asignatura.
library;

import 'package:flutter/material.dart';

import '../core/constants/app_icons.dart';

/// Renderiza uno de los **30 sprites creativos** de [AppIcons.sprites] con
/// degradado dual-tone, brillo superior y destello decorativo para reconocer
/// cada asignatura de inmediato entre muchas temáticas.
class SubjectSpriteIcon extends StatelessWidget {
  /// Crea el sprite visual correspondiente a [iconKey] y [colorHex].
  const SubjectSpriteIcon({
    super.key,
    required this.iconKey,
    this.colorHex,
    this.size = 48,
    this.selected = false,
  });

  /// Clave del sprite dentro de [AppIcons.sprites].
  final String iconKey;

  /// Color HEX personalizado (si es `null` usa el color propio del sprite).
  final String? colorHex;

  /// Ancho y alto cuadrado del sprite.
  final double size;

  /// Resalta el sprite con borde oscuro cuando está seleccionado en el editor.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final spec = AppIcons.spriteForKey(iconKey);
    final primary = colorHex != null && colorHex!.trim().isNotEmpty
        ? AppIcons.colorFromHex(colorHex!)
        : AppIcons.colorFromHex(spec.defaultColorHex);
    final secondary = Color.lerp(
      primary,
      AppIcons.colorFromHex(spec.secondaryColorHex),
      0.55,
    )!;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primary, secondary],
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: selected
            ? Border.all(color: const Color(0xFF172033), width: 2.6)
            : Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: selected ? 0.42 : 0.24),
            blurRadius: size * 0.28,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Reflejo curvo superior estilo insignia brillante.
          Positioned(
            top: size * 0.08,
            left: size * 0.14,
            right: size * 0.14,
            child: Container(
              height: size * 0.24,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(size * 0.2),
              ),
            ),
          ),
          // Pequeña chispa decorativa en la esquina superior derecha.
          Positioned(
            top: size * 0.13,
            right: size * 0.14,
            child: Container(
              width: size * 0.11,
              height: size * 0.11,
              decoration: const BoxDecoration(
                color: Color(0xFFFDE047),
                shape: BoxShape.circle,
              ),
            ),
          ),
          // Pictograma principal nítido.
          Icon(
            spec.icon,
            color: Colors.white,
            size: size * 0.52,
          ),
        ],
      ),
    );
  }
}
