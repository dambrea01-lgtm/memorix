/// Cabecera superior creativa con la asignatura actual, nick del estudiante,
/// barra de progreso animada y medalla creativa del número de nivel.
library;

import 'package:flutter/material.dart';

import '../core/constants/app_icons.dart';
import '../models/study_category.dart';
import '../models/user_profile.dart';
import 'subject_sprite_icon.dart';

/// Barra de estado superior creativa del estudiante de **Memorix**.
///
/// Presenta de un vistazo en la parte superior de la pantalla:
/// - La **asignatura** en la que se encuentra el estudiante (con su sprite creativo)
///   o el título de la sección general si está en el inicio.
/// - El **nick del estudiante** y su rango actual.
/// - Una **barra de progreso creativa** con degradado brillante y porcentaje hacia
///   el siguiente nivel.
/// - Una **medalla creativa del nivel** con el número destacado y destello dorado.
class StudentTopStatusBar extends StatelessWidget {
  /// Crea la barra superior conectada al [profile] del estudiante y, de forma
  /// opcional, a la [category] (asignatura) activa.
  const StudentTopStatusBar({
    super.key,
    required this.profile,
    this.category,
    this.fallbackTitle = 'Mis Asignaturas',
    this.subtitle,
  });

  /// Perfil activo del estudiante con su nick, puntos y nivel.
  final UserProfile profile;

  /// Asignatura en la que se encuentra actualmente el estudiante (si aplica).
  final StudyCategory? category;

  /// Título alternativo mostrado cuando no hay una asignatura abierta concreta.
  final String fallbackTitle;

  /// Subtítulo opcional adicional (por ejemplo, el nombre del tema en curso).
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final accent = category != null
        ? AppIcons.colorFromHex(category!.colorHex)
        : const Color(0xFF4F46E5);
    final deepAccent = Color.lerp(accent, const Color(0xFF0F172A), 0.58)!;
    final brightAccent = Color.lerp(accent, const Color(0xFF38BDF8), 0.35)!;
    final progressPct = (profile.levelProgress * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [deepAccent, accent, brightAccent],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Fila principal: Asignatura + Nick a la izquierda | Medalla creativa de Nivel a la derecha.
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (category != null)
                SubjectSpriteIcon(
                  iconKey: category!.icon,
                  colorHex: category!.colorHex,
                  size: 46,
                )
              else
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.32),
                    ),
                  ),
                  child: const Icon(
                    Icons.auto_stories_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category?.title ?? fallbackTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Insignia del nick del estudiante protegida contra anchos estrechos.
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.person_rounded,
                            size: 12,
                            color: Color(0xFFFDE047),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              profile.username,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.86),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Medalla creativa de Nivel con el número bien destacado.
              _CreativeLevelMedallion(
                level: profile.level,
                rankTitle: profile.rankTitle,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Barra de progreso creativa de experiencia hacia el siguiente nivel.
          Row(
            children: [
              const Icon(
                Icons.bolt_rounded,
                size: 14,
                color: Color(0xFFFDE047),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${profile.rankTitle} · ${profile.totalPoints} pts',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${profile.currentLevelPoints}/100 XP · $progressPct%',
                style: const TextStyle(
                  color: Color(0xFFFDE047),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Barra con contenedor brillante, relleno degradado y punto luminoso al extremo.
          LayoutBuilder(
            builder: (context, constraints) {
              final fillFraction = profile.levelProgress.clamp(0.04, 1.0);
              final fillWidth = constraints.maxWidth * fillFraction;
              return Container(
                height: 11,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 1,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutCubic,
                      width: fillWidth,
                      height: 11,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFFDE047),
                            Color(0xFF34D399),
                            Color(0xFF38BDF8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFDE047).withValues(alpha: 0.5),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                    // Brillo superior sobre la barra.
                    Positioned(
                      left: 4,
                      right: 4,
                      top: 2,
                      child: Container(
                        height: 2.5,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.26),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Medalla creativa con doble halo luminoso que resalta el número de nivel actual.
class _CreativeLevelMedallion extends StatelessWidget {
  const _CreativeLevelMedallion({
    required this.level,
    required this.rankTitle,
  });

  final int level;
  final String rankTitle;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Nivel $level · $rankTitle',
      child: Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFDE047), Color(0xFFF59E0B), Color(0xFFEA580C)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.85),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.48),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 3,
              right: 4,
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 11,
                color: Colors.white.withValues(alpha: 0.92),
              ),
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'NV',
                  style: TextStyle(
                    color: Color(0xFF451A03),
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.9,
                    height: 1.0,
                  ),
                ),
                Text(
                  '$level',
                  style: const TextStyle(
                    color: Color(0xFF451A03),
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
