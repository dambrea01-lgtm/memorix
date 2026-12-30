/// Catálogo de la **Zona de Juegos** con selector de temario JSON y 4 minijuegos.
library;

import 'package:flutter/material.dart';

import '../core/constants/app_icons.dart';
import '../core/theme/app_theme.dart';
import '../models/study_category.dart';
import '../models/study_topic.dart';
import '../state/memorix_store.dart';
import '../widgets/memi_mascot.dart';
import 'games/match_connect_game_screen.dart';
import 'games/memory_flip_game_screen.dart';
import 'games/quiz_speed_game_screen.dart';
import 'games/true_false_game_screen.dart';

/// Pantalla central de la **Zona de Juegos** de Memorix.
///
/// Permite elegir cualquier temática y temario JSON local y lanzar cualquiera
/// de los **4 minijuegos educativos** disponibles en `v0.2.0`:
/// 1. [MatchConnectGameScreen] (Conectar Conceptos)
/// 2. [MemoryFlipGameScreen] (Cartas Boca Abajo)
/// 3. [QuizSpeedGameScreen] (Quiz Contrarreloj)
/// 4. [TrueFalseGameScreen] (Verdadero o Falso Express)
class GamesHubScreen extends StatefulWidget {
  /// Crea la pantalla del catálogo de minijuegos vinculada a [store].
  const GamesHubScreen({
    super.key,
    required this.store,
    this.onGoCreateCards,
  });

  /// Estado reactivo que proporciona la temática y temario JSON activos.
  final MemorixStore store;

  /// Callback opcional para dirigir al usuario al Editor si no tiene tarjetas.
  final VoidCallback? onGoCreateCards;

  @override
  State<GamesHubScreen> createState() => _GamesHubScreenState();
}

class _GamesHubScreenState extends State<GamesHubScreen> {
  /// Valida que exista un temario con tarjetas antes de abrir el juego elegido.
  void _launchGame(Widget Function(StudyTopic topic) builder) {
    final topic = widget.store.selectedTopic;
    if (topic == null || topic.cards.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Selecciona una temática y un tema con tarjetas para jugar.',
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => builder(topic)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final hasAnyPlayable = store.hasPlayableTopics;
    final selectedCategory = store.selectedCategory;
    final selectedTopic = store.selectedTopic;
    final canPlaySelected =
        hasAnyPlayable && selectedTopic != null && selectedTopic.cards.isNotEmpty;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              const Text(
                'MEMORIX · ZONA DE JUEGOS',
                style: TextStyle(
                  color: AppTheme.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Entrena tu memoria jugando',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Elige un temario JSON y repasa sus conceptos con nuestros 4 minijuegos educativos interactivos.',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),

              // Mascota Memi animada adaptada a la sección Juegos (o alerta si no hay tarjetas).
              MemiCompanionBar(
                mood: hasAnyPlayable ? MemiMood.gaming : MemiMood.emptyAlert,
                message: hasAnyPlayable
                    ? '¡Modo arcade listo! Toca a Memi o elige uno de los 4 minijuegos para entrenar tus tarjetas.'
                    : 'No tienes ningún temario con tarjetas todavía. Los minijuegos necesitan tarjetas para funcionar.',
              ),
              const SizedBox(height: 16),

              // Bloqueo explícito cuando no existe ningún temario con tarjetas.
              if (!hasAnyPlayable) ...[
                Card(
                  color: Colors.redAccent.withValues(alpha: 0.06),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 40,
                          color: Colors.redAccent,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Juegos bloqueados: faltan tarjetas',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Crea al menos un temario con tarjetas (o importa el paquete de ejemplo desde tu Perfil) para desbloquear los 4 minijuegos.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 13.5,
                            height: 1.4,
                          ),
                        ),
                        if (widget.onGoCreateCards != null) ...[
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: widget.onGoCreateCards,
                            icon: const Icon(Icons.add_circle_outline_rounded),
                            label: const Text('Crear mi primer temario'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ] else ...[
              // Selector de temática y tema JSON activo.
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.tune_rounded,
                            color: AppTheme.primary,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Temario activo para jugar',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 640;
                          final catDropdown = DropdownButtonFormField<String>(
                            key: ValueKey('cat_${selectedCategory?.id}'),
                            initialValue: selectedCategory?.id,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Temática',
                            ),
                            items: store.categories
                                .map(
                                  (StudyCategory c) => DropdownMenuItem(
                                    value: c.id,
                                    child: Text(
                                      '${c.title} (${c.topics.length} temas)',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (catId) {
                              if (catId != null) store.selectCategory(catId);
                            },
                          );

                          final topicDropdown = DropdownButtonFormField<String>(
                            key: ValueKey(
                              'topic_${selectedCategory?.id}_${selectedTopic?.id}',
                            ),
                            initialValue: selectedTopic?.id,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Tema (JSON)',
                            ),
                            items: (selectedCategory?.topics ?? [])
                                .map(
                                  (StudyTopic t) => DropdownMenuItem(
                                    value: t.id,
                                    child: Text(
                                      '${t.title} (${t.cards.length} tarjetas)',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (topicId) {
                              if (selectedCategory != null && topicId != null) {
                                store.selectTopic(selectedCategory.id, topicId);
                              }
                            },
                          );

                          if (isWide) {
                            return Row(
                              children: [
                                Expanded(child: catDropdown),
                                const SizedBox(width: 14),
                                Expanded(child: topicDropdown),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              catDropdown,
                              const SizedBox(height: 12),
                              topicDropdown,
                            ],
                          );
                        },
                      ),
                      if (selectedTopic != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppIcons.colorFromHex(
                              selectedCategory?.colorHex ?? '#6C63FF',
                            ).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.check_circle_outline_rounded,
                                size: 18,
                                color: AppIcons.colorFromHex(
                                  selectedCategory?.colorHex ?? '#6C63FF',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Listo para jugar con "${selectedTopic.title}" (${selectedTopic.cards.length} conceptos).',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              ],

              const Text(
                '4 Minijuegos disponibles · v0.2.0',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),

              // Cuadrícula responsiva con los 4 minijuegos educativos y estado de superación.
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 680 ? 2 : 1;
                  final beaten = selectedTopic == null
                      ? const <String>[]
                      : store.profile.completedGamesForTopic(selectedTopic.id);
                  final games = [
                    _PlayableGameCard(
                      title: 'Conectar Conceptos',
                      badge: 'CLÁSICO · RONDAS',
                      description:
                          'Relaciona cada término con su definición correcta por rondas y suma puntos al completar el temario.',
                      icon: Icons.hub_rounded,
                      color: AppTheme.primary,
                      completed: beaten.contains('match'),
                      onPlay: canPlaySelected
                          ? () => _launchGame(
                                (topic) => MatchConnectGameScreen(
                                  store: store,
                                  topic: topic,
                                ),
                              )
                          : null,
                    ),
                    _PlayableGameCard(
                      title: 'Cartas Boca Abajo',
                      badge: 'MEMORIA · CONEXIÓN',
                      description:
                          'Tablero de cartas ocultas. Voltea parejas de Concepto y Definición y memoriza dónde está cada una.',
                      icon: Icons.grid_view_rounded,
                      color: AppTheme.accentMint,
                      completed: beaten.contains('memory'),
                      onPlay: canPlaySelected
                          ? () => _launchGame(
                                (topic) => MemoryFlipGameScreen(
                                  store: store,
                                  topic: topic,
                                ),
                              )
                          : null,
                    ),
                    _PlayableGameCard(
                      title: 'Quiz Contrarreloj',
                      badge: 'NUEVO · 4 OPCIONES',
                      description:
                          'Responde preguntas tipo test contra el reloj (20s), acumula multiplicadores de racha y repasa tus fallos.',
                      icon: Icons.timer_rounded,
                      color: const Color(0xFFF59E0B),
                      completed: beaten.contains('quiz'),
                      onPlay: canPlaySelected
                          ? () => _launchGame(
                                (topic) => QuizSpeedGameScreen(
                                  store: store,
                                  topic: topic,
                                ),
                              )
                          : null,
                    ),
                    _PlayableGameCard(
                      title: 'Verdadero o Falso Express',
                      badge: 'NUEVO · 3 VIDAS',
                      description:
                          'Ráfaga rápida: decide si la definición corresponde al concepto real antes de perder tus 3 corazones.',
                      icon: Icons.rule_rounded,
                      color: const Color(0xFFE11D48),
                      completed: beaten.contains('true_false'),
                      onPlay: canPlaySelected
                          ? () => _launchGame(
                                (topic) => TrueFalseGameScreen(
                                  store: store,
                                  topic: topic,
                                ),
                              )
                          : null,
                    ),
                  ];

                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: games.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      mainAxisExtent: constraints.maxWidth < 380 ? 276 : 258,
                    ),
                    itemBuilder: (_, index) => games[index],
                  );
                },
              ),
              const SizedBox(height: 26),

              const Text(
                'Próximos modos (Hoja de ruta v0.3.0)',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              const Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _UpcomingGameTile(
                    title: 'Mix Multitemática',
                    version: 'v0.3.0',
                    subtitle:
                        'Mezcla tarjetas de distintos temarios en un reto final con desbloqueo por puntuación.',
                    icon: Icons.auto_fix_high_rounded,
                  ),
                  _UpcomingGameTile(
                    title: 'Repaso Espaciado (SRS)',
                    version: 'v0.3.0',
                    subtitle:
                        'Algoritmo inteligente que repite con mayor frecuencia los conceptos que más fallas.',
                    icon: Icons.psychology_alt_rounded,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta interactiva para cada minijuego jugable con indicador de superación.
class _PlayableGameCard extends StatelessWidget {
  const _PlayableGameCard({
    required this.title,
    required this.badge,
    required this.description,
    required this.icon,
    required this.color,
    required this.completed,
    required this.onPlay,
  });

  final String title;
  final String badge;
  final String description;
  final IconData icon;
  final Color color;
  final bool completed;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: completed
              ? AppTheme.accentMint.withValues(alpha: 0.55)
              : AppTheme.border,
          width: completed ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: color,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
                if (completed) ...[
                  const SizedBox(width: 6),
                  const Tooltip(
                    message: 'Superado en este temario',
                    child: Icon(
                      Icons.verified_rounded,
                      color: AppTheme.accentMint,
                      size: 22,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 13.5,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onPlay,
                style: FilledButton.styleFrom(backgroundColor: color),
                icon: Icon(
                  onPlay == null
                      ? Icons.lock_outline_rounded
                      : Icons.play_arrow_rounded,
                ),
                label: Text(
                  onPlay == null ? 'Requiere tarjetas' : 'Jugar ahora',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta informativa para próximos modos planificados en futuras versiones.
class _UpcomingGameTile extends StatelessWidget {
  const _UpcomingGameTile({
    required this.title,
    required this.version,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String version;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Card(
        color: AppTheme.surface.withValues(alpha: 0.78),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppTheme.textMuted, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.background,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Text(
                            version,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
