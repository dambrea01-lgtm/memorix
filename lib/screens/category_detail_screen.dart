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
import 'professor_classroom_screen.dart';
import 'topic_cards_manager_screen.dart';

/// Pantalla unificada de una **Asignatura** en **Memorix**.
///
/// Muestra en la parte superior la barra creativa del estudiante
/// ([StudentTopStatusBar]) con la asignatura actual, el nick del estudiante, su
/// barra de progreso y la medalla creativa de nivel.
///
/// Dentro de cada tema presenta **3 bloques creativos integrados**:
/// 1. **Tarjetas de estudio** (acceso directo al visor 3D y gestor de tarjetas).
/// 2. **Juegos del tema** (contador `0/4`..`4/4` y selector de los 4 minijuegos).
/// 3. **Clase del Profesor Memo** (acceso directo al aula animada si existe, o
///    botón para crearla enlazada a ese tema).
class CategoryDetailScreen extends StatelessWidget {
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
                                onEditTopic(null, categoryId: category.id);
                              },
                              icon: const Icon(Icons.edit_note_rounded),
                              label: const Text('Crear primer tema'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...category.topics.map((topic) {
                      final linkedLesson = store.lessonForTopic(topic.id);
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
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Título del tema y menú de acciones.
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            topic.title,
                                            style: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w900,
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
                                        } else if (action == 'view_code') {
                                          _showTopicCodePreview(context, topic);
                                        } else if (action == 'edit') {
                                          onEditTopic(
                                            topic,
                                            categoryId: category.id,
                                          );
                                        } else if (action == 'edit_lesson' &&
                                            linkedLesson != null) {
                                          onCreateOrEditLesson(linkedLesson);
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
                                      itemBuilder: (_) => [
                                        const PopupMenuItem(
                                          value: 'manage',
                                          child: Text(
                                            'Revisar / editar tarjetas',
                                          ),
                                        ),
                                        const PopupMenuItem(
                                          value: 'edit',
                                          child: Text('Editar temario completo'),
                                        ),
                                        if (linkedLesson != null)
                                          const PopupMenuItem(
                                            value: 'edit_lesson',
                                            child: Text(
                                              'Editar clase del Profesor Memo',
                                            ),
                                          ),
                                        const PopupMenuItem(
                                          value: 'view_code',
                                          child: Text(
                                            'Ver / copiar archivo avanzado',
                                          ),
                                        ),
                                        const PopupMenuItem(
                                          value: 'delete',
                                          child: Text(
                                            'Eliminar tema',
                                            style: TextStyle(color: Colors.red),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),

                                // Resumen compacto de estado (Tarjetas, Juegos, Clase).
                                TopicProgressBadges(
                                  profile: store.profile,
                                  topicId: topic.id,
                                  lessonId: linkedLesson?.id,
                                ),
                                const SizedBox(height: 14),

                                // BLOQUE CREATIVO 1: TARJETAS DE ESTUDIO (+ BAÚL DE REVISIÓN)
                                _CreativeCardsStrip(
                                  cardCount: topic.cards.length,
                                  taggedCount: taggedCardsCount,
                                  vaultCount: vaultCardsCount,
                                  completed: cardsDone,
                                  accent: accent,
                                  onStudy: topic.cards.isEmpty
                                      ? null
                                      : () {
                                          store.selectTopic(
                                            topic.categoryId,
                                            topic.id,
                                          );
                                          // Navegamos dentro del Navigator anidado para mantener
                                          // siempre visible el menú inferior.
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) => FlashcardsScreen(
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
                                        builder: (_) => TopicCardsManagerScreen(
                                          store: store,
                                          topicId: topic.id,
                                        ),
                                      ),
                                    );
                                  },
                                  onOpenVault: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => TopicCardsManagerScreen(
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
                                  beatenGames: beatenGames,
                                  canPlay: topic.cards.isNotEmpty,
                                  onPlay: () => _showGamePicker(context, topic),
                                ),
                                const SizedBox(height: 10),

                                // BLOQUE CREATIVO 3: CLASE DEL PROFESOR MEMO
                                if (linkedLesson != null)
                                  _CreativeProfessorClassStrip(
                                    lesson: linkedLesson,
                                    completed: lessonDone,
                                    onOpenClass: () =>
                                        _openClassroom(context, linkedLesson),
                                    onManageDialogues: () =>
                                        onCreateOrEditLesson(linkedLesson),
                                  )
                                else
                                  _CreateProfessorClassStrip(
                                    onCreateClass: () => onCreateOrEditLesson(
                                      null,
                                      categoryId: category.id,
                                      topicId: topic.id,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),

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
                          onOpenClass: () => _openClassroom(context, lesson),
                          onManageDialogues: () => onCreateOrEditLesson(lesson),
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

/// Botón de icono creativo con insignia de lápiz dorada en la esquina inferior
/// derecha para identificar al instante acciones de gestión/edición
/// (tarjetas o diálogos del Profesor Memo).
class _CreativeManageIconButton extends StatelessWidget {
  const _CreativeManageIconButton({
    required this.baseIcon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData baseIcon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Container(
            width: 38,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.34),
                width: 1,
              ),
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
              child: actions,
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
    final gradientColors = completed
        ? const [Color(0xFF065F46), Color(0xFF059669)]
        : const [Color(0xFF0369A1), Color(0xFF0284C7)];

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
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    completed ? Icons.verified_rounded : Icons.style_rounded,
                    color: const Color(0xFFFDE047),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        completed
                            ? 'Tarjetas de estudio · Repasadas ✔'
                            : 'Tarjetas de estudio',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFFDE047),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        taggedCount > 0
                            ? '$cardCount tarjetas · $taggedCount clasificadas'
                            : '$cardCount tarjetas 3D interactivas',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.94),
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
                  onPressed: onManage,
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: onStudy,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: completed
                        ? const Color(0xFF065F46)
                        : const Color(0xFF0369A1),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 36),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: Text(
                    completed ? 'Repasar' : 'Estudiar',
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
class _CreativeGamesStrip extends StatelessWidget {
  const _CreativeGamesStrip({
    required this.beatenGames,
    required this.canPlay,
    required this.onPlay,
  });

  final List<String> beatenGames;
  final bool canPlay;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final allBeaten = beatenGames.length >= 4;
    final gradientColors = allBeaten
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
      ),
      child: _RightAlignedStripRow(
        horizontalThreshold: 300,
        info: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                allBeaten
                    ? Icons.emoji_events_rounded
                    : Icons.sports_esports_rounded,
                color: const Color(0xFFFDE047),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    allBeaten
                        ? 'Juegos del tema · 4/4 Superados ✔'
                        : 'Juegos del tema · ${beatenGames.length}/4 superados',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFFDE047),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: const Size(0, 36),
          ),
          icon: const Icon(Icons.play_arrow_rounded, size: 18),
          label: Text(
            canPlay ? 'Jugar' : 'Sin tarjetas',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bloque creativo de la **Clase del Profesor Memo** integrado en cada tema
/// que dispone de lección animada, con botón creativo para gestionar diálogos.
class _CreativeProfessorClassStrip extends StatelessWidget {
  const _CreativeProfessorClassStrip({
    required this.lesson,
    required this.completed,
    required this.onOpenClass,
    required this.onManageDialogues,
  });

  final SchoolLesson lesson;
  final bool completed;
  final VoidCallback onOpenClass;
  final VoidCallback onManageDialogues;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: completed
              ? const [Color(0xFF065F46), Color(0xFF059669)]
              : const [Color(0xFF1E1B4B), Color(0xFF4338CA)],
        ),
        borderRadius: BorderRadius.circular(15),
      ),
      child: _RightAlignedStripRow(
        info: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                completed ? Icons.verified_rounded : Icons.school_rounded,
                color: const Color(0xFFFDE047),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    completed
                        ? 'Clase del Profesor Memo · Leída ✔'
                        : 'Clase del Profesor Memo',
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
                      color: Colors.white.withValues(alpha: 0.92),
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
              onPressed: onManageDialogues,
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: onOpenClass,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: completed
                    ? const Color(0xFF065F46)
                    : AppTheme.primaryDark,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                minimumSize: const Size(0, 36),
              ),
              icon: const Icon(Icons.play_arrow_rounded, size: 18),
              label: Text(
                completed ? 'Repasar' : 'Ir a clase',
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

/// Aviso sutil con acceso rápido para crear una clase del Profesor Memo cuando
/// un tema todavía no dispone de ella.
class _CreateProfessorClassStrip extends StatelessWidget {
  const _CreateProfessorClassStrip({required this.onCreateClass});

  final VoidCallback onCreateClass;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.school_outlined,
                size: 18,
                color: AppTheme.textMuted,
              ),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Sin clase del Profesor Memo aún',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: onCreateClass,
            icon: const Icon(Icons.add_rounded, size: 17),
            label: const Text('Crear clase'),
          ),
        ],
      ),
    );
  }
}
