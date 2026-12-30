/// Sistema visual de iconos y colores para distinguir qué clases, tarjetas y
/// juegos han sido completados y cuáles siguen pendientes.
library;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/user_profile.dart';

/// Conjunto compacto de 3 insignias visuales por tema:
/// - **Tarjetas**: repasadas (azul/verde brillante) vs pendientes.
/// - **Juegos**: contador de juegos distintos superados (`0/4` a `4/4`).
/// - **Clase Profesor Memo**: leída, pendiente o sin clase.
class TopicProgressBadges extends StatelessWidget {
  /// Crea las insignias de progreso para el tema [topicId] y su clase opcional [lessonId].
  const TopicProgressBadges({
    super.key,
    required this.profile,
    required this.topicId,
    this.lessonId,
  });

  /// Perfil actual del usuario con el historial de progreso.
  final UserProfile profile;

  /// Identificador del temario evaluado.
  final String topicId;

  /// Identificador de la clase de Escuela asociada, o `null` si este tema no tiene clase.
  final String? lessonId;

  @override
  Widget build(BuildContext context) {
    final cardsDone = profile.isFlashcardsCompleted(topicId);
    final gamesCount = profile.gamesCompletedCountForTopic(topicId);
    final gamesDone = gamesCount > 0;
    final hasLesson = lessonId != null && lessonId!.isNotEmpty;
    final lessonDone = hasLesson && profile.isLessonCompleted(lessonId!);

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _StatusChip(
          icon: cardsDone
              ? Icons.style_rounded
              : Icons.style_outlined,
          label: cardsDone ? 'Tarjetas ✔' : 'Tarjetas',
          completed: cardsDone,
          activeColor: const Color(0xFF0284C7),
        ),
        _StatusChip(
          icon: gamesCount >= 4
              ? Icons.emoji_events_rounded
              : gamesDone
                  ? Icons.sports_esports_rounded
                  : Icons.sports_esports_outlined,
          label: gamesDone ? 'Juegos $gamesCount/4' : 'Juegos 0/4',
          completed: gamesDone,
          activeColor: gamesCount >= 4
              ? const Color(0xFFD97706)
              : AppTheme.accentMint,
        ),
        if (hasLesson)
          _StatusChip(
            icon: lessonDone
                ? Icons.school_rounded
                : Icons.school_outlined,
            label: lessonDone ? 'Clase leída ✔' : 'Clase pendiente',
            completed: lessonDone,
            activeColor: const Color(0xFF7C3AED),
          ),
      ],
    );
  }
}

/// Insignia individual para indicar si una clase de Escuela está completada o pendiente.
class LessonStatusBadge extends StatelessWidget {
  /// Crea la insignia de estado de lectura de una clase del Profesor Memo.
  const LessonStatusBadge({
    super.key,
    required this.completed,
  });

  /// `true` cuando el estudiante ha terminado la clase al menos una vez.
  final bool completed;

  @override
  Widget build(BuildContext context) {
    return _StatusChip(
      icon: completed ? Icons.verified_rounded : Icons.schedule_rounded,
      label: completed ? 'Completada' : 'Pendiente',
      completed: completed,
      activeColor: AppTheme.accentMint,
    );
  }
}

/// Píldora reutilizable con estado completado (color vivo) vs pendiente (tono suave).
class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.icon,
    required this.label,
    required this.completed,
    required this.activeColor,
  });

  final IconData icon;
  final String label;
  final bool completed;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final fg = completed ? activeColor : AppTheme.textMuted;
    final bg = completed
        ? activeColor.withValues(alpha: 0.13)
        : AppTheme.background;
    final border = completed
        ? activeColor.withValues(alpha: 0.45)
        : AppTheme.border;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: completed ? FontWeight.w800 : FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
