import 'package:flutter/material.dart';

import '../core/constants/app_icons.dart';
import '../core/theme/app_theme.dart';
import '../models/study_category.dart';
import '../models/study_topic.dart';
import '../state/memorix_store.dart';
import 'games/match_connect_game_screen.dart';
import 'games/memory_flip_game_screen.dart';

class GamesHubScreen extends StatefulWidget {
  const GamesHubScreen({super.key, required this.store});

  final MemorixStore store;

  @override
  State<GamesHubScreen> createState() => _GamesHubScreenState();
}

class _GamesHubScreenState extends State<GamesHubScreen> {
  void _launchGame(Widget Function(StudyTopic topic) builder) {
    final topic = widget.store.selectedTopic;
    if (topic == null || topic.cards.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona una temática y un tema con tarjetas para jugar.'),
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
    final selectedCategory = store.selectedCategory;
    final selectedTopic = store.selectedTopic;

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
                'Elige un temario JSON y repasa sus conceptos con nuestro set de minijuegos interactivos.',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 20),

              // Active deck selector
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.tune_rounded, color: AppTheme.primary, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Temario activo para jugar',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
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

              const Text(
                'Juegos disponibles · v0.1.0',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),

              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 680;
                  final cards = [
                    _PlayableGameCard(
                      title: 'Conectar Conceptos',
                      badge: 'CLÁSICO · RONDAS',
                      description:
                          'Relaciona cada término de la columna izquierda con su definición correcta. Completa todas las parejas para avanzar de ronda y sumar puntos.',
                      icon: Icons.hub_rounded,
                      color: AppTheme.primary,
                      onPlay: () => _launchGame(
                        (topic) => MatchConnectGameScreen(
                          store: store,
                          topic: topic,
                        ),
                      ),
                    ),
                    _PlayableGameCard(
                      title: 'Cartas Boca Abajo',
                      badge: 'MEMORIA · CONEXIÓN',
                      description:
                          'Tablero de cartas boca abajo. Voltea dos cartas para descubrir conceptos y definiciones, memoriza su posición y conéctalas todas.',
                      icon: Icons.grid_view_rounded,
                      color: AppTheme.accentMint,
                      onPlay: () => _launchGame(
                        (topic) => MemoryFlipGameScreen(
                          store: store,
                          topic: topic,
                        ),
                      ),
                    ),
                  ];

                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: cards[0]),
                        const SizedBox(width: 16),
                        Expanded(child: cards[1]),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      cards[0],
                      const SizedBox(height: 14),
                      cards[1],
                    ],
                  );
                },
              ),
              const SizedBox(height: 26),

              const Text(
                'Próximos juegos (Hoja de ruta)',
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
                    title: 'Quiz Contrarreloj',
                    version: 'v0.2.0',
                    subtitle: 'Elige la definición correcta entre 4 opciones antes de que acabe el tiempo.',
                    icon: Icons.timer_outlined,
                  ),
                  _UpcomingGameTile(
                    title: 'Verdadero o Falso',
                    version: 'v0.2.0',
                    subtitle: 'Ráfaga rápida: decide si el concepto coincide con la definición mostrada.',
                    icon: Icons.rule_rounded,
                  ),
                  _UpcomingGameTile(
                    title: 'Mix de Temáticas',
                    version: 'v0.3.0',
                    subtitle: 'Combina tarjetas de varios temarios y desbloquea retos por puntuación.',
                    icon: Icons.auto_fix_high_rounded,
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

class _PlayableGameCard extends StatelessWidget {
  const _PlayableGameCard({
    required this.title,
    required this.badge,
    required this.description,
    required this.icon,
    required this.color,
    required this.onPlay,
  });

  final String title;
  final String badge;
  final String description;
  final IconData icon;
  final Color color;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(width: 12),
                Container(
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
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 14,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onPlay,
                style: FilledButton.styleFrom(backgroundColor: color),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Jugar ahora'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
    return SizedBox(
      width: 310,
      child: Card(
        color: AppTheme.surface.withValues(alpha: 0.75),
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
