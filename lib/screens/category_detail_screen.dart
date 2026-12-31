/// Pantalla unificada de detalle de una **Asignatura** (Tarjetas + Juegos + Clases
/// del Profesor Memo), con cabecera creativa del estudiante y barra inferior persistente.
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
import '../widgets/student_top_status_bar.dart';
import 'flashcards_screen.dart';
import 'games/match_connect_game_screen.dart';
import 'games/memory_flip_game_screen.dart';
import 'games/quiz_speed_game_screen.dart';
import 'games/true_false_game_screen.dart';
import 'lesson_dialogues_manager_screen.dart';
import 'professor_classroom_screen.dart';
import 'topic_cards_manager_screen.dart';

/// Pantalla unificada de una **Asignatura** en **Memorix**.
///
/// Muestra en la parte superior la barra creativa del estudiante
/// ([StudentTopStatusBar]) con la asignatura actual, el nick del estudiante, su
/// barra de progreso y la medalla creativa de nivel.
///
/// Permite **contraer y desplegar** cada tema individualmente o todos a la vez
/// (*Contraer todo / Desplegar todo*): al contraer se muestra únicamente la
/// lista compacta de temas con su insignia numérica y un conjunto de iconos
/// creativos que indican qué categorías (*Tarjetas*, *Juegos*, *Profesor Memo*)
/// están activadas en ese tema.
class CategoryDetailScreen extends StatefulWidget {
  /// Crea la vista unificada de la asignatura identificada por [categoryId].
  const CategoryDetailScreen({
    super.key,
    required this.store,
    required this.categoryId,
    required this.onEditTopic,
    required this.onCreateOrEditLesson,
  });

  /// Estado global de la aplicación.
  final MemorixStore store;

  /// Identificador de la asignatura seleccionada.
  final String categoryId;

  /// Callback invocado al pulsar "Editar" o "Añadir tema" (tarjetas).
  final void Function(StudyTopic? topic, {String? categoryId}) onEditTopic;

  /// Callback invocado para crear o editar una clase del Profesor Memo.
  final void Function(
    SchoolLesson? lesson, {
    String? categoryId,
    String? topicId,
  }) onCreateOrEditLesson;

  /// Cantidad mínima de tarjetas necesarias en un tema para habilitar los 4 minijuegos.
  static const int minCardsForGames = 4;

  @override
  State<CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

/// Estado interno de [CategoryDetailScreen] que gestiona qué temas están desplegados
/// (por defecto todos arrancan contraídos en vista compacta).
class _CategoryDetailScreenState extends State<CategoryDetailScreen> {
  /// Identificadores de temas actualmente desplegados (por defecto vacío = todo contraído).
  final Set<String> _expandedTopicIds = {};

  /// Acceso directo al almacén global.
  MemorixStore get store => widget.store;

  /// Identificador de la asignatura activa.
  String get categoryId => widget.categoryId;

  /// Alterna el estado contraído/desplegado de un tema concreto [topicId].
  void _toggleTopicCollapsed(String topicId) {
    setState(() {
      if (_expandedTopicIds.contains(topicId)) {
        _expandedTopicIds.remove(topicId);
      } else {
        _expandedTopicIds.add(topicId);
      }
    });
  }

  /// Despliega todos los temas de [topics], o los contrae todos si ya estaban desplegados.
  void _toggleAllTopics(List<StudyTopic> topics) {
    final allExpanded =
        topics.isNotEmpty && topics.every((t) => _expandedTopicIds.contains(t.id));
    setState(() {
      if (allExpanded) {
        _expandedTopicIds.clear();
      } else {
        _expandedTopicIds
          ..clear()
          ..addAll(topics.map((t) => t.id));
      }
    });
  }

  /// Abre un diálogo con el código del temario y botón de copia rápida.
  void _showTopicCodePreview(BuildContext context, StudyTopic topic) {
    final pretty = topic.toPrettyPortableJson();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Archivo avanzado · ${topic.title}'),
        content: SizedBox(
          width: 620,
          height: 400,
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
                const SnackBar(
                  content: Text('Archivo copiado al portapapeles.'),
                ),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copiar'),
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
          // Navegamos en el Navigator anidado para que el menú inferior nunca desaparezca.
          Navigator.of(context).push(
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

  /// Abre el aula animada de Flutter Flame manteniendo visible el menú inferior.
  void _openClassroom(BuildContext context, SchoolLesson lesson) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfessorClassroomScreen(
          store: store,
          lesson: lesson,
        ),
      ),
    );
  }

  /// Abre el gestor visual de diálogos del Profesor Memo manteniendo visible el menú inferior.
  void _openDialoguesManager(
    BuildContext context, {
    required String categoryId,
    String? topicId,
    String? lessonId,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LessonDialoguesManagerScreen(
          store: store,
          categoryId: categoryId,
          topicId: topicId,
          lessonId: lessonId,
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
        final allCategoryLessons = store.lessonsForCategory(category.id);
        final topicIds = category.topics.map((t) => t.id).toSet();
        final extraLessons = allCategoryLessons
            .where((l) => l.topicId == null || !topicIds.contains(l.topicId))
            .toList();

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
                  widget.onEditTopic(null, categoryId: category.id);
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
                        'Se eliminarán sus ${category.topics.length} temarios (${category.totalCards} tarjetas) y sus clases del Profesor Memo asociadas.',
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
                  // Cabecera creativa superior: Asignatura + Nick + Barra XP + Nivel.
                  StudentTopStatusBar(
                    profile: store.profile,
                    category: category,
                    subtitle:
                        '${category.topics.length} temas · ${category.totalCards} tarjetas',
                  ),
                  const SizedBox(height: 12),

                  const MemiCompanionBar(
                    mood: MemiMood.studying,
                    message:
                        'Cada tema reúne tus Tarjetas, tus Juegos y la Clase del Profesor Memo en bloques visuales para estudiar a tu ritmo.',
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
                              'Esta asignatura aún no tiene temas creados.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Usa la pestaña Crear para añadir tu primer tema con tarjetas y su clase del Profesor Memo.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () {
                                store.selectCategory(category.id);
                                widget.onEditTopic(null, categoryId: category.id);
                              },
                              icon: const Icon(Icons.edit_note_rounded),
                              label: const Text('Crear primer tema'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    // Barra de control para desplegar o contraer todos los temarios de golpe.
                    Builder(
                      builder: (context) {
                        final allExpanded = category.topics.every(
                          (t) => _expandedTopicIds.contains(t.id),
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Temarios (${category.topics.length})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.tonalIcon(
                                onPressed: () =>
                                    _toggleAllTopics(category.topics),
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                ),
                                icon: Icon(
                                  allExpanded
                                      ? Icons.unfold_less_rounded
                                      : Icons.unfold_more_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  allExpanded
                                      ? 'Contraer todo'
                                      : 'Desplegar todo',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    ...List.generate(category.topics.length, (topicIndex) {
                      final topic = category.topics[topicIndex];
                      final topicNumber = topicIndex + 1;
                      final isCollapsed = !_expandedTopicIds.contains(topic.id);
                      final linkedLesson = store.lessonForTopic(topic.id);
                      final hasCards = topic.cards.isNotEmpty;
                      final canPlayGames =
                          topic.cards.length >= CategoryDetailScreen.minCardsForGames;
                      final hasLesson = linkedLesson != null &&
                          linkedLesson.dialogues.isNotEmpty;
                      final cardsDone =
                          store.profile.isFlashcardsCompleted(topic.id);
                      final beatenGames =
                          store.profile.completedGamesForTopic(topic.id);
                      final lessonDone = linkedLesson != null &&
                          store.profile.isLessonCompleted(linkedLesson.id);
                      final taggedCardsCount =
                          topic.cards.where((c) => c.tag != null).length;
                      final vaultCardsCount =
                          topic.cards.where((c) => c.isInVault).length;

                      return Padding(
                        padding: EdgeInsets.only(bottom: isCollapsed ? 10 : 16),
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: Padding(
                            padding: EdgeInsets.all(isCollapsed ? 12 : 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Cabecera interactiva: toca para contraer/desplegar este temario.
                                InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () => _toggleTopicCollapsed(topic.id),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      _CreativeTopicNumberBadge(
                                        number: topicNumber,
                                        accent: accent,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              topic.displayTitle,
                                              maxLines: isCollapsed ? 1 : 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize:
                                                    isCollapsed ? 15.5 : 17,
                                                fontWeight: FontWeight.w900,
                                                color: AppTheme.textPrimary,
                                              ),
                                            ),
                                            if (isCollapsed) ...[
                                              const SizedBox(height: 6),
                                              // Iconos creativos de qué categorías están activadas en este tema.
                                              _TopicActiveCategoryIcons(
                                                hasCards: hasCards,
                                                cardsDone: cardsDone,
                                                canPlayGames: canPlayGames,
                                                allGamesDone:
                                                    beatenGames.length >= 4,
                                                hasLesson: hasLesson,
                                                lessonDone: lessonDone,
                                                vaultCount: vaultCardsCount,
                                              ),
                                            ] else if (topic.metadata.description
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
                                      IconButton(
                                        tooltip: isCollapsed
                                            ? 'Desplegar tema'
                                            : 'Contraer tema',
                                        visualDensity: VisualDensity.compact,
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 32,
                                          minHeight: 32,
                                        ),
                                        onPressed: () =>
                                            _toggleTopicCollapsed(topic.id),
                                        icon: AnimatedRotation(
                                          turns: isCollapsed ? 0.0 : 0.5,
                                          duration:
                                              const Duration(milliseconds: 200),
                                          child: const Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            color: AppTheme.textMuted,
                                          ),
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 32,
                                          minHeight: 32,
                                        ),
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
                                          } else if (action == 'view_code') {
                                            _showTopicCodePreview(
                                              context,
                                              topic,
                                            );
                                          } else if (action == 'edit') {
                                            widget.onEditTopic(
                                              topic,
                                              categoryId: category.id,
                                            );
                                          } else if (action == 'edit_lesson') {
                                            _openDialoguesManager(
                                              context,
                                              categoryId: category.id,
                                              topicId: topic.id,
                                              lessonId: linkedLesson?.id,
                                            );
                                          } else if (action == 'delete') {
                                            final ok =
                                                await showDoubleConfirmDeleteDialog(
                                              context,
                                              itemLabel: topic.displayTitle,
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
                                            child: Text(
                                              'Editar temario completo',
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'edit_lesson',
                                            child: Text(
                                              'Gestionar diálogos del Profesor Memo',
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'view_code',
                                            child: Text(
                                              'Ver / copiar archivo avanzado',
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text(
                                              'Eliminar tema',
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                // Cuerpo desplegable con insignias y los 3 bloques creativos.
                                AnimatedCrossFade(
                                  duration: const Duration(milliseconds: 220),
                                  crossFadeState: isCollapsed
                                      ? CrossFadeState.showFirst
                                      : CrossFadeState.showSecond,
                                  firstChild: const SizedBox.shrink(),
                                  secondChild: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 10),
                                      TopicProgressBadges(
                                        profile: store.profile,
                                        topicId: topic.id,
                                        lessonId: linkedLesson?.id,
                                      ),
                                      const SizedBox(height: 14),

                                      // BLOQUE CREATIVO 1: TARJETAS DE ESTUDIO (+ BAÚL)
                                      _CreativeCardsStrip(
                                        cardCount: topic.cards.length,
                                        taggedCount: taggedCardsCount,
                                        vaultCount: vaultCardsCount,
                                        completed: cardsDone,
                                        accent: accent,
                                        onStudy: !hasCards
                                            ? null
                                            : () {
                                                store.selectTopic(
                                                  topic.categoryId,
                                                  topic.id,
                                                );
                                                Navigator.of(context).push(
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
                                        onManage: () {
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
                                        onOpenVault: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  TopicCardsManagerScreen(
                                                store: store,
                                                topicId: topic.id,
                                                initialVaultOnly: true,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                      const SizedBox(height: 10),

                                      // BLOQUE CREATIVO 2: JUEGOS DEL TEMA
                                      _CreativeGamesStrip(
                                        cardCount: topic.cards.length,
                                        minCardsRequired: CategoryDetailScreen
                                            .minCardsForGames,
                                        beatenGames: beatenGames,
                                        onPlay: () =>
                                            _showGamePicker(context, topic),
                                      ),
                                      const SizedBox(height: 10),

                                      // BLOQUE CREATIVO 3: CLASE DEL PROFESOR MEMO
                                      _CreativeProfessorClassStrip(
                                        lesson: linkedLesson,
                                        completed: lessonDone,
                                        onOpenClass: hasLesson
                                            ? () => _openClassroom(
                                                  context,
                                                  linkedLesson,
                                                )
                                            : null,
                                        onManageDialogues: () =>
                                            _openDialoguesManager(
                                          context,
                                          categoryId: category.id,
                                          topicId: topic.id,
                                          lessonId: linkedLesson?.id,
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
                    }),
                  ],

                  // Clases generales adicionales de la asignatura no enlazadas a un tema.
                  if (extraLessons.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Otras clases del Profesor Memo',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...extraLessons.map((lesson) {
                      final done = store.profile.isLessonCompleted(lesson.id);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _CreativeProfessorClassStrip(
                          lesson: lesson,
                          completed: done,
                          onOpenClass: lesson.dialogues.isNotEmpty
                              ? () => _openClassroom(context, lesson)
                              : null,
                          onManageDialogues: () => _openDialoguesManager(
                            context,
                            categoryId: category.id,
                            lessonId: lesson.id,
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Fila compacta de iconos creativos mostrada cuando un temario está contraído,
/// indicando visualmente qué categorías (*Tarjetas*, *Juegos*, *Profesor Memo*
/// y *Baúl*) están activadas o desactivadas en ese tema.
class _TopicActiveCategoryIcons extends StatelessWidget {
  const _TopicActiveCategoryIcons({
    required this.hasCards,
    required this.cardsDone,
    required this.canPlayGames,
    required this.allGamesDone,
    required this.hasLesson,
    required this.lessonDone,
    required this.vaultCount,
  });

  final bool hasCards;
  final bool cardsDone;
  final bool canPlayGames;
  final bool allGamesDone;
  final bool hasLesson;
  final bool lessonDone;
  final int vaultCount;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        _CompactCategoryIconChip(
          icon: Icons.style_rounded,
          active: hasCards,
          completed: cardsDone,
          activeColor: const Color(0xFF0284C7),
          tooltip: hasCards
              ? (cardsDone ? 'Tarjetas activas (repasadas)' : 'Tarjetas activas')
              : 'Sin tarjetas todavía',
        ),
        _CompactCategoryIconChip(
          icon: Icons.sports_esports_rounded,
          active: canPlayGames,
          completed: allGamesDone,
          activeColor: const Color(0xFFE11D48),
          tooltip: canPlayGames
              ? (allGamesDone ? 'Juegos activos (4/4)' : 'Juegos disponibles')
              : 'Juegos bloqueados (faltan tarjetas)',
        ),
        _CompactCategoryIconChip(
          icon: Icons.school_rounded,
          active: hasLesson,
          completed: lessonDone,
          activeColor: const Color(0xFF4F46E5),
          tooltip: hasLesson
              ? (lessonDone
                  ? 'Clase del Profesor Memo (leída)'
                  : 'Clase del Profesor Memo activa')
              : 'Sin clase del Profesor Memo',
        ),
        if (vaultCount > 0)
          _CompactCategoryIconChip(
            icon: Icons.inventory_2_rounded,
            active: true,
            completed: false,
            activeColor: const Color(0xFFD97706),
            tooltip: 'Baúl de revisión ($vaultCount)',
          ),
      ],
    );
  }
}

/// Icono individual compacto usado en [_TopicActiveCategoryIcons] para señalar
/// con color vivo si la categoría está activada (y check verde si está completada)
/// o en gris suave si está desactivada.
class _CompactCategoryIconChip extends StatelessWidget {
  const _CompactCategoryIconChip({
    required this.icon,
    required this.active,
    required this.completed,
    required this.activeColor,
    required this.tooltip,
  });

  final IconData icon;
  final bool active;
  final bool completed;
  final Color activeColor;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final color = !active
        ? AppTheme.textMuted.withValues(alpha: 0.45)
        : completed
            ? AppTheme.accentMint
            : activeColor;

    return Tooltip(
      message: tooltip,
      child: Container(
        width: 28,
        height: 24,
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.14) : AppTheme.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? color.withValues(alpha: 0.5) : AppTheme.border,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, size: 14, color: color),
            if (active && completed)
              Positioned(
                right: 1.5,
                bottom: 1.5,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppTheme.accentMint,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Insignia creativa e independiente para el número dinámico de cada temario.
///
/// Calcula su numeración (`01`, `02`, `03`...) según la posición real del tema
/// dentro de la asignatura: si se borra el tema 1, el tema 2 pasa automáticamente
/// a lucir el número `01` sin tocar su nombre.
class _CreativeTopicNumberBadge extends StatelessWidget {
  const _CreativeTopicNumberBadge({
    required this.number,
    required this.accent,
  });

  final int number;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final secondary = Color.lerp(accent, const Color(0xFF0F172A), 0.32)!;
    final formatted = number.toString().padLeft(2, '0');

    return Tooltip(
      message: 'Temario #$number',
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [accent, secondary],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.45),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.28),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 4,
              right: 5,
              child: Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: Color(0xFFFDE047),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'TEMA',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 7.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                    height: 1.0,
                  ),
                ),
                Text(
                  formatted,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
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

/// Botón de icono creativo con insignia de lápiz dorada en la esquina inferior
/// derecha para identificar al instante acciones de gestión/edición.
///
/// Cuando [highlighted] es `true` (por ejemplo, cuando el tema todavía no tiene
/// tarjetas o diálogos), se pinta con un degradado colorido llamativo y sombra
/// para incitar al usuario a entrar y crear contenido.
class _CreativeManageIconButton extends StatelessWidget {
  const _CreativeManageIconButton({
    required this.baseIcon,
    required this.tooltip,
    required this.onPressed,
    this.highlighted = false,
    this.highlightColors = const [Color(0xFF4F46E5), Color(0xFF7C3AED)],
  });

  final IconData baseIcon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool highlighted;
  final List<Color> highlightColors;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Container(
            width: 40,
            height: 36,
            decoration: BoxDecoration(
              gradient: highlighted
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: highlightColors,
                    )
                  : null,
              color: highlighted ? null : Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: highlighted
                    ? const Color(0xFFFDE047)
                    : Colors.white.withValues(alpha: 0.34),
                width: highlighted ? 1.6 : 1,
              ),
              boxShadow: highlighted
                  ? [
                      BoxShadow(
                        color: highlightColors.first.withValues(alpha: 0.42),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(baseIcon, color: Colors.white, size: 19),
                Positioned(
                  right: 3,
                  bottom: 3,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFDE047),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.edit_rounded,
                      size: 9.5,
                      color: Color(0xFF451A03),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Distribución responsiva consistente para los 3 bloques creativos de cada tema:
/// en pantallas amplias coloca la info a la izquierda y los botones a la derecha;
/// en pantallas estrechas apila la info arriba y alinea siempre los botones a la derecha.
class _RightAlignedStripRow extends StatelessWidget {
  const _RightAlignedStripRow({
    required this.info,
    required this.actions,
    this.horizontalThreshold = 340,
  });

  final Widget info;
  final Widget actions;
  final double horizontalThreshold;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= horizontalThreshold) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: info),
              const SizedBox(width: 10),
              actions,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            info,
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: actions,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Bloque creativo de **Tarjetas de estudio** dentro de cada tema, con acceso
/// directo al **Baúl de revisión** cuando haya tarjetas enviadas a cuarentena.
class _CreativeCardsStrip extends StatelessWidget {
  const _CreativeCardsStrip({
    required this.cardCount,
    required this.taggedCount,
    required this.vaultCount,
    required this.completed,
    required this.accent,
    required this.onStudy,
    required this.onManage,
    required this.onOpenVault,
  });

  final int cardCount;
  final int taggedCount;
  final int vaultCount;
  final bool completed;
  final Color accent;
  final VoidCallback? onStudy;
  final VoidCallback onManage;
  final VoidCallback onOpenVault;

  @override
  Widget build(BuildContext context) {
    final hasCards = cardCount > 0;
    final gradientColors = !hasCards
        ? const [Color(0xFFDCE7F2), Color(0xFFE7EFF7)]
        : completed
            ? const [Color(0xFF065F46), Color(0xFF059669)]
            : const [Color(0xFF0369A1), Color(0xFF0284C7)];
    final titleColor =
        hasCards ? const Color(0xFFFDE047) : const Color(0xFF475569);
    final subtitleColor = hasCards
        ? Colors.white.withValues(alpha: 0.94)
        : const Color(0xFF64748B);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(15),
        border: hasCards
            ? null
            : Border.all(
                color: const Color(0xFF0284C7).withValues(alpha: 0.28),
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RightAlignedStripRow(
            info: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: hasCards
                        ? Colors.white.withValues(alpha: 0.18)
                        : const Color(0xFF0284C7).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    completed && hasCards
                        ? Icons.verified_rounded
                        : Icons.style_rounded,
                    color: hasCards
                        ? const Color(0xFFFDE047)
                        : const Color(0xFF64748B),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        !hasCards
                            ? 'Tarjetas de estudio · Sin tarjetas'
                            : completed
                                ? 'Tarjetas de estudio · Repasadas ✔'
                                : 'Tarjetas de estudio',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        !hasCards
                            ? 'Pulsa el botón de editar para agregar tarjetas'
                            : taggedCount > 0
                                ? '$cardCount tarjetas · $taggedCount clasificadas'
                                : '$cardCount tarjetas 3D interactivas',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: subtitleColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _CreativeManageIconButton(
                  baseIcon: Icons.style_rounded,
                  tooltip: 'Gestionar / editar tarjetas',
                  highlighted: !hasCards,
                  highlightColors: const [
                    Color(0xFF0284C7),
                    Color(0xFF06B6D4),
                  ],
                  onPressed: onManage,
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: hasCards ? onStudy : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: completed
                        ? const Color(0xFF065F46)
                        : const Color(0xFF0369A1),
                    disabledBackgroundColor:
                        Colors.white.withValues(alpha: 0.55),
                    disabledForegroundColor: const Color(0xFF94A3B8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 36),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: Text(
                    completed && hasCards ? 'Repasar' : 'Estudiar',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Baúl interactivo de cuarentena visible al instante cuando hay tarjetas por revisar.
          if (vaultCount > 0) ...[
            const SizedBox(height: 10),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onOpenVault,
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFF59E0B),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.inventory_2_rounded,
                      color: Color(0xFFB45309),
                      size: 19,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        vaultCount == 1
                            ? 'Baúl de revisión · 1 tarjeta en cuarentena'
                            : 'Baúl de revisión · $vaultCount tarjetas en cuarentena',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF78350F),
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Revisar',
                      style: TextStyle(
                        color: Color(0xFFB45309),
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFFB45309),
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bloque creativo de **Juegos del tema** dentro de cada tema con progreso `0/4`..`4/4`.
///
/// Si no hay suficientes tarjetas ([minCardsRequired]), aparece en su misma
/// gama cálida pero desactivado indicando que necesitas agregar tarjetas para jugar.
class _CreativeGamesStrip extends StatelessWidget {
  const _CreativeGamesStrip({
    required this.cardCount,
    required this.minCardsRequired,
    required this.beatenGames,
    required this.onPlay,
  });

  final int cardCount;
  final int minCardsRequired;
  final List<String> beatenGames;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final canPlay = cardCount >= minCardsRequired;
    final allBeaten = canPlay && beatenGames.length >= 4;
    final gradientColors = !canPlay
        ? const [Color(0xFFF3E6E3), Color(0xFFF6ECEE)]
        : allBeaten
            ? const [Color(0xFF065F46), Color(0xFF10B981)]
            : const [Color(0xFFB45309), Color(0xFFE11D48)];

    const miniIcons = <(String, IconData)>[
      ('match', Icons.hub_rounded),
      ('memory', Icons.grid_view_rounded),
      ('quiz', Icons.timer_rounded),
      ('true_false', Icons.rule_rounded),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(15),
        border: canPlay
            ? null
            : Border.all(
                color: const Color(0xFFE11D48).withValues(alpha: 0.24),
              ),
      ),
      child: _RightAlignedStripRow(
        horizontalThreshold: 300,
        info: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: canPlay
                    ? Colors.white.withValues(alpha: 0.18)
                    : const Color(0xFFE11D48).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                !canPlay
                    ? Icons.lock_outline_rounded
                    : allBeaten
                        ? Icons.emoji_events_rounded
                        : Icons.sports_esports_rounded,
                color: canPlay
                    ? const Color(0xFFFDE047)
                    : const Color(0xFF881337).withValues(alpha: 0.55),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    !canPlay
                        ? 'Juegos del tema · Bloqueado'
                        : allBeaten
                            ? 'Juegos del tema · 4/4 Superados ✔'
                            : 'Juegos del tema · ${beatenGames.length}/4 superados',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: canPlay
                          ? const Color(0xFFFDE047)
                          : const Color(0xFF6B4F4F),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  if (!canPlay)
                    Text(
                      cardCount == 0
                          ? 'Necesitas agregar tarjetas para poder jugar'
                          : 'Necesitas agregar tarjetas para poder jugar ($cardCount/$minCardsRequired)',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF7F5A5A),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: miniIcons.map((entry) {
                        final ok = beatenGames.contains(entry.$1);
                        return Padding(
                          padding: const EdgeInsets.only(right: 5),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: ok
                                  ? const Color(0xFFFDE047)
                                  : Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              entry.$2,
                              size: 12,
                              color: ok
                                  ? const Color(0xFF451A03)
                                  : Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: FilledButton.icon(
          onPressed: canPlay ? onPlay : null,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: allBeaten
                ? const Color(0xFF065F46)
                : const Color(0xFFBE123C),
            disabledBackgroundColor: Colors.white.withValues(alpha: 0.55),
            disabledForegroundColor: const Color(0xFF9E7B7B),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: const Size(0, 36),
          ),
          icon: Icon(
            canPlay ? Icons.play_arrow_rounded : Icons.lock_outline_rounded,
            size: 18,
          ),
          label: const Text(
            'Jugar',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bloque creativo de la **Clase del Profesor Memo** integrado en cada tema.
///
/// Cuando el tema aún no dispone de diálogos, aparece en su misma tonalidad
/// índigo pero desactivado y con el botón de gestionar diálogos colorido para
/// animar al estudiante a crear la clase.
class _CreativeProfessorClassStrip extends StatelessWidget {
  const _CreativeProfessorClassStrip({
    required this.lesson,
    required this.completed,
    required this.onOpenClass,
    required this.onManageDialogues,
  });

  final SchoolLesson? lesson;
  final bool completed;
  final VoidCallback? onOpenClass;
  final VoidCallback onManageDialogues;

  @override
  Widget build(BuildContext context) {
    final hasLesson = lesson != null && lesson!.dialogues.isNotEmpty;
    final gradientColors = !hasLesson
        ? const [Color(0xFFE5E4F4), Color(0xFFECEBF8)]
        : completed
            ? const [Color(0xFF065F46), Color(0xFF059669)]
            : const [Color(0xFF1E1B4B), Color(0xFF4338CA)];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(15),
        border: hasLesson
            ? null
            : Border.all(
                color: const Color(0xFF4338CA).withValues(alpha: 0.26),
              ),
      ),
      child: _RightAlignedStripRow(
        info: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: hasLesson
                    ? Colors.white.withValues(alpha: 0.16)
                    : const Color(0xFF4338CA).withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                completed && hasLesson
                    ? Icons.verified_rounded
                    : Icons.school_rounded,
                color: hasLesson
                    ? const Color(0xFFFDE047)
                    : const Color(0xFF5B5A7A),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    !hasLesson
                        ? 'Clase del Profesor Memo · Sin diálogos'
                        : completed
                            ? 'Clase del Profesor Memo · Leída ✔'
                            : 'Clase del Profesor Memo',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: hasLesson
                          ? const Color(0xFFFDE047)
                          : const Color(0xFF4E4C6E),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    hasLesson
                        ? '${lesson!.dialogues.length} diálogos animados'
                        : 'Pulsa el botón de editar para añadir diálogos',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: hasLesson
                          ? Colors.white.withValues(alpha: 0.92)
                          : const Color(0xFF6B6A88),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CreativeManageIconButton(
              baseIcon: Icons.chat_bubble_rounded,
              tooltip: 'Gestionar / editar diálogos',
              highlighted: !hasLesson,
              highlightColors: const [
                Color(0xFF4F46E5),
                Color(0xFF7C3AED),
              ],
              onPressed: onManageDialogues,
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: hasLesson ? onOpenClass : null,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: completed
                    ? const Color(0xFF065F46)
                    : AppTheme.primaryDark,
                disabledBackgroundColor: Colors.white.withValues(alpha: 0.55),
                disabledForegroundColor: const Color(0xFF9190AD),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                minimumSize: const Size(0, 36),
              ),
              icon: const Icon(Icons.play_arrow_rounded, size: 18),
              label: Text(
                completed && hasLesson ? 'Repasar' : 'Ir a clase',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
