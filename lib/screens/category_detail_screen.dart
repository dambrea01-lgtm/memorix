/// Pantalla de detalle que lista los temarios, progreso visual y clases
/// vinculadas de una asignatura concreta manteniendo la barra inferior visible.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_icons.dart';
import '../core/theme/app_theme.dart';
import '../models/school_lesson.dart';
import '../models/study_topic.dart';
import '../state/memorix_store.dart';
import '../widgets/confirm_dialogs.dart';
import '../widgets/memi_mascot.dart';
import '../widgets/progress_status_badges.dart';
import '../widgets/subject_sprite_icon.dart';
import 'flashcards_screen.dart';
import 'games/match_connect_game_screen.dart';
import 'games/memory_flip_game_screen.dart';
import 'games/quiz_speed_game_screen.dart';
import 'games/true_false_game_screen.dart';
import 'professor_classroom_screen.dart';
import 'topic_cards_manager_screen.dart';

/// Pantalla de detalle de una **Asignatura** concreta dentro de *Tarjetas*.
///
/// Muestra la cabecera con el sprite creativo de la asignatura y el listado de
/// temarios con sus insignias de progreso ([TopicProgressBadges]). Cuando un
/// temario dispone de clase del Prof. Memo, se integra una tarjeta creativa
/// propia dentro de ese temario para entrar directamente al aula.
class CategoryDetailScreen extends StatelessWidget {
  /// Crea el detalle de la asignatura identificada por [categoryId].
  const CategoryDetailScreen({
    super.key,
    required this.store,
    required this.categoryId,
    required this.onEditTopic,
  });

  /// Estado global de la aplicación.
  final MemorixStore store;

  /// Identificador de la asignatura seleccionada.
  final String categoryId;

  /// Callback invocado al pulsar "Editar" o "Añadir tema".
  final void Function(StudyTopic? topic, {String? categoryId}) onEditTopic;

  /// Abre un diálogo con el JSON formateado del [topic] y botón de copia rápida.
  void _showJsonPreview(BuildContext context, StudyTopic topic) {
    final pretty = topic.toPrettyPortableJson();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('JSON · ${topic.title}'),
        content: SizedBox(
          width: 620,
          height: 420,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                pretty,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  color: Color(0xFFE2E8F0),
                  height: 1.45,
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: pretty));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('JSON copiado al portapapeles.')),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copiar JSON'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  /// Abre una hoja inferior con los 4 minijuegos educativos disponibles para [topic],
  /// indicando cuáles han sido superados ya por el estudiante.
  void _showGamePicker(BuildContext context, StudyTopic topic) {
    final beaten = store.profile.completedGamesForTopic(topic.id);

    Widget buildGameTile({
      required String gameKey,
      required IconData icon,
      required Color color,
      required String title,
      required String subtitle,
      required WidgetBuilder screenBuilder,
    }) {
      final isBeaten = beaten.contains(gameKey);
      return ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isBeaten
                ? AppTheme.accentMint.withValues(alpha: 0.55)
                : AppTheme.border,
          ),
        ),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (isBeaten)
              const Icon(
                Icons.verified_rounded,
                size: 18,
                color: AppTheme.accentMint,
              ),
          ],
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.play_arrow_rounded),
        onTap: () {
          Navigator.pop(context);
          store.selectTopic(topic.categoryId, topic.id);
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(builder: screenBuilder),
          );
        },
      );
    }

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Elige un minijuego',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                '${topic.title} · ${beaten.length}/4 superados',
                style: const TextStyle(color: AppTheme.textMuted),
              ),
              const SizedBox(height: 16),
              buildGameTile(
                gameKey: 'match',
                icon: Icons.hub_rounded,
                color: AppTheme.primary,
                title: 'Conectar Conceptos',
                subtitle: 'Relaciona cada término con su definición por rondas.',
                screenBuilder: (_) => MatchConnectGameScreen(
                  store: store,
                  topic: topic,
                ),
              ),
              const SizedBox(height: 10),
              buildGameTile(
                gameKey: 'memory',
                icon: Icons.grid_view_rounded,
                color: AppTheme.accentMint,
                title: 'Cartas Boca Abajo (Memoria)',
                subtitle:
                    'Voltea las cartas y conecta parejas de concepto y definición.',
                screenBuilder: (_) => MemoryFlipGameScreen(
                  store: store,
                  topic: topic,
                ),
              ),
              const SizedBox(height: 10),
              buildGameTile(
                gameKey: 'quiz',
                icon: Icons.timer_rounded,
                color: const Color(0xFFF59E0B),
                title: 'Quiz Contrarreloj',
                subtitle: 'Test de 4 opciones con reloj de 20 segundos y rachas.',
                screenBuilder: (_) => QuizSpeedGameScreen(
                  store: store,
                  topic: topic,
                ),
              ),
              const SizedBox(height: 10),
              buildGameTile(
                gameKey: 'true_false',
                icon: Icons.rule_rounded,
                color: const Color(0xFFE11D48),
                title: 'Verdadero o Falso Express',
                subtitle:
                    'Ráfaga con 3 vidas: decide si la definición es correcta.',
                screenBuilder: (_) => TrueFalseGameScreen(
                  store: store,
                  topic: topic,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final category = store.categoryById(categoryId);
        if (category == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Asignatura')),
            body: const Center(child: Text('Asignatura no encontrada.')),
          );
        }

        final accent = AppIcons.colorFromHex(category.colorHex);
        final reviewedTopics = category.topics
            .where((t) => store.profile.hasAnyProgressForTopic(
                  t.id,
                  lessonId: store.lessonForTopic(t.id)?.id,
                ))
            .length;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              category.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                tooltip: 'Añadir tema',
                onPressed: () {
                  store.selectCategory(category.id);
                  onEditTopic(null, categoryId: category.id);
                },
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
              IconButton(
                tooltip: 'Eliminar asignatura completa',
                onPressed: () async {
                  final ok = await showDoubleConfirmDeleteDialog(
                    context,
                    itemLabel: category.title,
                    warningDetail:
                        'Se eliminarán sus ${category.topics.length} temarios (${category.totalCards} tarjetas) y sus clases de Escuela asociadas.',
                  );
                  if (ok && context.mounted) {
                    await store.deleteCategory(category.id);
                    if (context.mounted) Navigator.of(context).pop();
                  }
                },
                icon: const Icon(
                  Icons.delete_forever_outlined,
                  color: Colors.redAccent,
                ),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  // Cabecera limpia con el sprite creativo de la asignatura.
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Row(
                      children: [
                        SubjectSpriteIcon(
                          iconKey: category.icon,
                          colorHex: category.colorHex,
                          size: 56,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                category.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                category.description,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${category.topics.length} temarios · ${category.totalCards} tarjetas · $reviewedTopics con progreso',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: accent,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const MemiCompanionBar(
                    mood: MemiMood.studying,
                    message:
                        'Las insignias de color en cada tema te indican qué tarjetas, juegos y clases del Prof. Memo ya completaste.',
                  ),
                  const SizedBox(height: 14),

                  if (category.topics.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.note_add_outlined,
                              size: 44,
                              color: AppTheme.textMuted,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Esta asignatura aún no tiene temarios de tarjetas.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Usa la pestaña Crear para añadir tarjetas visualmente o importar un archivo JSON.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () {
                                store.selectCategory(category.id);
                                onEditTopic(null, categoryId: category.id);
                              },
                              icon: const Icon(Icons.edit_note_rounded),
                              label: const Text('Crear primer temario'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...category.topics.map((topic) {
                      final linkedLesson = store.lessonForTopic(topic.id);
                      final lessonDone = linkedLesson != null &&
                          store.profile.isLessonCompleted(linkedLesson.id);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: accent.withValues(
                                                    alpha: 0.12,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  '${topic.cards.length} tarjetas',
                                                  style: TextStyle(
                                                    color: accent,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              if (topic.isCustom)
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: AppTheme.background,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      8,
                                                    ),
                                                  ),
                                                  child: const Text(
                                                    'JSON local',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: AppTheme.textMuted,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            topic.title,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                          if (topic.metadata.description
                                              .isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              topic.metadata.description,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: AppTheme.textMuted,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      onSelected: (action) async {
                                        if (action == 'manage') {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  TopicCardsManagerScreen(
                                                store: store,
                                                topicId: topic.id,
                                              ),
                                            ),
                                          );
                                        } else if (action == 'view_json') {
                                          _showJsonPreview(context, topic);
                                        } else if (action == 'edit') {
                                          onEditTopic(
                                            topic,
                                            categoryId: category.id,
                                          );
                                        } else if (action == 'delete') {
                                          final ok =
                                              await showDoubleConfirmDeleteDialog(
                                            context,
                                            itemLabel: topic.title,
                                            warningDetail:
                                                'Se eliminarán las ${topic.cards.length} tarjetas de este temario.',
                                          );
                                          if (ok) {
                                            await store
                                                .deleteCustomTopic(topic.id);
                                          }
                                        }
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'manage',
                                          child: Text(
                                            'Revisar / editar tarjetas',
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: 'edit',
                                          child: Text('Editar temario completo'),
                                        ),
                                        PopupMenuItem(
                                          value: 'view_json',
                                          child: Text('Ver / Copiar JSON'),
                                        ),
                                        PopupMenuItem(
                                          value: 'delete',
                                          child: Text(
                                            'Eliminar temario',
                                            style: TextStyle(color: Colors.red),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),

                                // Sistema visual creativo de progreso (tarjetas, juegos, clase).
                                TopicProgressBadges(
                                  profile: store.profile,
                                  topicId: topic.id,
                                  lessonId: linkedLesson?.id,
                                ),

                                // Bloque creativo de clase del Prof. Memo SOLO si este tema dispone de clase.
                                if (linkedLesson != null) ...[
                                  const SizedBox(height: 12),
                                  _InlineProfessorClassBanner(
                                    lesson: linkedLesson,
                                    completed: lessonDone,
                                    onOpenClass: () {
                                      Navigator.of(
                                        context,
                                        rootNavigator: true,
                                      ).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ProfessorClassroomScreen(
                                            store: store,
                                            lesson: linkedLesson,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],

                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: topic.cards.isEmpty
                                          ? null
                                          : () {
                                              store.selectTopic(
                                                topic.categoryId,
                                                topic.id,
                                              );
                                              Navigator.of(
                                                context,
                                                rootNavigator: true,
                                              ).push(
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      FlashcardsScreen(
                                                    store: store,
                                                    category: category,
                                                    initialTopic: topic,
                                                  ),
                                                ),
                                              );
                                            },
                                      icon: const Icon(
                                        Icons.style_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Estudiar'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: topic.cards.isEmpty
                                          ? null
                                          : () =>
                                              _showGamePicker(context, topic),
                                      icon: const Icon(
                                        Icons.sports_esports_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Jugar'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                TopicCardsManagerScreen(
                                              store: store,
                                              topicId: topic.id,
                                            ),
                                          ),
                                        );
                                      },
                                      icon: const Icon(
                                        Icons.checklist_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Gestionar tarjetas'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Tarjeta creativa integrada únicamente dentro de los temarios que disponen de
/// una clase animada del Prof. Memo, reflejando visualmente si ya fue leída.
class _InlineProfessorClassBanner extends StatelessWidget {
  const _InlineProfessorClassBanner({
    required this.lesson,
    required this.completed,
    required this.onOpenClass,
  });

  final SchoolLesson lesson;
  final bool completed;
  final VoidCallback onOpenClass;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: completed
              ? [const Color(0xFF065F46), const Color(0xFF059669)]
              : [const Color(0xFF1E1B4B), const Color(0xFF4338CA)],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  completed ? Icons.verified_rounded : Icons.school_rounded,
                  color: const Color(0xFFFDE047),
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      completed
                          ? 'Clase del Prof. Memo · Leída ✔'
                          : 'Clase disponible del Prof. Memo',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFFDE047),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${lesson.dialogues.length} diálogos animados',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          FilledButton.icon(
            onPressed: onOpenClass,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: completed
                  ? const Color(0xFF065F46)
                  : AppTheme.primaryDark,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(0, 36),
            ),
            icon: const Icon(Icons.play_arrow_rounded, size: 18),
            label: Text(
              completed ? 'Repasar' : 'Ir a clase',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}
