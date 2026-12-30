/// Pantalla interior de la **Escuela** para una asignatura concreta.
///
/// Lista todos los temarios de tarjetas de la asignatura seleccionada indicando
/// de forma visual y creativa qué temas tienen clase del Prof. Memo, cuáles
/// están completados (clase, tarjetas y juegos) y permitiendo crear una clase
/// nueva directamente enlazada a cualquier tema sin clase.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_icons.dart';
import '../core/theme/app_theme.dart';
import '../models/school_lesson.dart';
import '../state/memorix_store.dart';
import '../widgets/confirm_dialogs.dart';
import '../widgets/memi_mascot.dart';
import '../widgets/progress_status_badges.dart';
import '../widgets/subject_sprite_icon.dart';
import 'professor_classroom_screen.dart';

/// Vista detallada de una **Asignatura** dentro de la sección **Escuela**.
///
/// Muestra la cabecera visual con el sprite de la asignatura, el progreso global
/// de clases leídas y cada uno de los temas de tarjetas indicando claramente si
/// disponen de clase del Prof. Memo o permiten crear una nueva.
class SchoolSubjectLessonsScreen extends StatelessWidget {
  /// Crea la pantalla de clases y temarios para la asignatura [categoryId].
  const SchoolSubjectLessonsScreen({
    super.key,
    required this.store,
    required this.categoryId,
    required this.onCreateOrEditLesson,
  });

  /// Almacén global reactivo de Memorix.
  final MemorixStore store;

  /// Identificador de la asignatura seleccionada desde la Escuela.
  final String categoryId;

  /// Callback para abrir el Editor en modo Escuela precargando una clase
  /// existente o vinculando una nueva al [categoryId] y [topicId] indicados.
  final void Function(
    SchoolLesson? lesson, {
    String? categoryId,
    String? topicId,
  }) onCreateOrEditLesson;

  /// Muestra un modal oscuro con el JSON portable de [lesson] y copia rápida.
  void _showLessonJsonDialog(BuildContext context, SchoolLesson lesson) {
    final pretty = lesson.toPrettyPortableJson();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'JSON · ${lesson.title}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        content: SizedBox(
          width: 620,
          height: 380,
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
                  content: Text('JSON de clase copiado al portapapeles.'),
                ),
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

  /// Abre el aula animada de Flutter Flame a pantalla completa para [lesson].
  void _openClassroom(BuildContext context, SchoolLesson lesson) {
    Navigator.of(context, rootNavigator: true).push(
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
            appBar: AppBar(title: const Text('Escuela')),
            body: const Center(child: Text('Asignatura no encontrada.')),
          );
        }

        final accent = AppIcons.colorFromHex(category.colorHex);
        final allCategoryLessons = store.lessonsForCategory(category.id);
        final topicIds = category.topics.map((t) => t.id).toSet();

        // Lecciones generales que pertenecen a esta asignatura sin estar
        // vinculadas a un tema de tarjetas concreto.
        final extraLessons = allCategoryLessons
            .where((l) => l.topicId == null || !topicIds.contains(l.topicId))
            .toList();

        final completedLessons = allCategoryLessons
            .where((l) => store.profile.isLessonCompleted(l.id))
            .length;
        final totalLessons = allCategoryLessons.length;
        final progress =
            totalLessons == 0 ? 0.0 : completedLessons / totalLessons;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              category.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                tooltip: 'Crear clase para esta asignatura',
                onPressed: () => onCreateOrEditLesson(
                  null,
                  categoryId: category.id,
                ),
                icon: const Icon(Icons.add_comment_outlined),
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
                  // Cabecera visual de la asignatura con sprite y progreso de clases.
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            SubjectSpriteIcon(
                              iconKey: category.icon,
                              colorHex: category.colorHex,
                              size: 54,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    category.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    category.description.isEmpty
                                        ? 'Temarios y clases animadas del Prof. Memo.'
                                        : category.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${category.topics.length} temarios · $totalLessons clases del Prof. Memo',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: accent,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$completedLessons/$totalLessons leídas',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 7,
                            backgroundColor: AppTheme.background,
                            color: totalLessons > 0 &&
                                    completedLessons == totalLessons
                                ? AppTheme.accentMint
                                : accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  const MemiCompanionBar(
                    mood: MemiMood.listening,
                    message:
                        'Aquí ves todos los temas de esta asignatura: entra en las clases del Prof. Memo o crea una clase nueva en los temas que aún no tengan.',
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Temarios de la asignatura',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),

                  if (category.topics.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.topic_outlined,
                              size: 42,
                              color: AppTheme.textMuted,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Esta asignatura aún no tiene temarios de tarjetas.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Puedes crear una clase general del Prof. Memo o añadir temarios desde la pestaña Crear.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: () => onCreateOrEditLesson(
                                null,
                                categoryId: category.id,
                              ),
                              icon: const Icon(Icons.add_comment_rounded),
                              label: const Text('Crear clase con el Prof. Memo'),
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
                        padding: const EdgeInsets.only(bottom: 12),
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
                                          Text(
                                            topic.title,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${topic.cards.length} tarjetas de estudio',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: accent,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (linkedLesson != null)
                                      PopupMenuButton<String>(
                                        padding: EdgeInsets.zero,
                                        onSelected: (action) async {
                                          if (action == 'edit') {
                                            onCreateOrEditLesson(linkedLesson);
                                          } else if (action == 'json') {
                                            _showLessonJsonDialog(
                                              context,
                                              linkedLesson,
                                            );
                                          } else if (action == 'delete') {
                                            final ok =
                                                await showDoubleConfirmDeleteDialog(
                                              context,
                                              itemLabel: linkedLesson.title,
                                              warningDetail:
                                                  'Se eliminarán sus ${linkedLesson.dialogues.length} diálogos del profesor.',
                                            );
                                            if (ok) {
                                              await store
                                                  .deleteCustomSchoolLesson(
                                                linkedLesson.id,
                                              );
                                            }
                                          }
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Text('Editar clase'),
                                          ),
                                          PopupMenuItem(
                                            value: 'json',
                                            child: Text('Ver / Copiar JSON'),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text(
                                              'Eliminar clase',
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                TopicProgressBadges(
                                  profile: store.profile,
                                  topicId: topic.id,
                                  lessonId: linkedLesson?.id,
                                ),
                                const SizedBox(height: 12),

                                // Bloque creativo diferenciado según exista o no clase del Prof. Memo.
                                if (linkedLesson != null)
                                  _LinkedLessonStrip(
                                    lesson: linkedLesson,
                                    accent: accent,
                                    completed: lessonDone,
                                    onEnterClass: () =>
                                        _openClassroom(context, linkedLesson),
                                  )
                                else
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppTheme.background,
                                      borderRadius: BorderRadius.circular(14),
                                      border:
                                          Border.all(color: AppTheme.border),
                                    ),
                                    child: Wrap(
                                      spacing: 10,
                                      runSpacing: 8,
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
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
                                                'Sin clase del Prof. Memo aún',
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
                                          onPressed: () => onCreateOrEditLesson(
                                            null,
                                            categoryId: category.id,
                                            topicId: topic.id,
                                          ),
                                          icon: const Icon(
                                            Icons.add_rounded,
                                            size: 18,
                                          ),
                                          label: const Text('Crear clase'),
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

                  // Lecciones generales adicionales no enlazadas a un tema específico.
                  if (extraLessons.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Clases generales de la asignatura',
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
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        lesson.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    LessonStatusBadge(completed: done),
                                    PopupMenuButton<String>(
                                      padding: EdgeInsets.zero,
                                      onSelected: (action) async {
                                        if (action == 'edit') {
                                          onCreateOrEditLesson(lesson);
                                        } else if (action == 'json') {
                                          _showLessonJsonDialog(
                                            context,
                                            lesson,
                                          );
                                        } else if (action == 'delete') {
                                          final ok =
                                              await showDoubleConfirmDeleteDialog(
                                            context,
                                            itemLabel: lesson.title,
                                            warningDetail:
                                                'Se eliminarán sus ${lesson.dialogues.length} diálogos.',
                                          );
                                          if (ok) {
                                            await store
                                                .deleteCustomSchoolLesson(
                                              lesson.id,
                                            );
                                          }
                                        }
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'edit',
                                          child: Text('Editar clase'),
                                        ),
                                        PopupMenuItem(
                                          value: 'json',
                                          child: Text('Ver / Copiar JSON'),
                                        ),
                                        PopupMenuItem(
                                          value: 'delete',
                                          child: Text(
                                            'Eliminar clase',
                                            style:
                                                TextStyle(color: Colors.red),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                _LinkedLessonStrip(
                                  lesson: lesson,
                                  accent: accent,
                                  completed: done,
                                  onEnterClass: () =>
                                      _openClassroom(context, lesson),
                                ),
                              ],
                            ),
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

/// Bloque interior interactivo que muestra la clase del Prof. Memo vinculada
/// a un tema, con sus animaciones destacadas y el botón para entrar al aula.
class _LinkedLessonStrip extends StatelessWidget {
  const _LinkedLessonStrip({
    required this.lesson,
    required this.accent,
    required this.completed,
    required this.onEnterClass,
  });

  final SchoolLesson lesson;
  final Color accent;
  final bool completed;
  final VoidCallback onEnterClass;

  @override
  Widget build(BuildContext context) {
    final previewAnims = lesson.dialogues.map((d) => d.animation).toSet().take(3);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: completed
              ? [const Color(0xFF064E3B), const Color(0xFF047857)]
              : [const Color(0xFF1E1B4B), const Color(0xFF312E81)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  completed
                      ? Icons.verified_rounded
                      : Icons.auto_awesome_rounded,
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
                      lesson.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${lesson.professorName} · ${lesson.dialogues.length} diálogos',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: previewAnims.map((anim) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(anim.icon, size: 12, color: const Color(0xFFFDE047)),
                        const SizedBox(width: 4),
                        Text(
                          anim.label,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onEnterClass,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: completed
                    ? const Color(0xFF065F46)
                    : AppTheme.primaryDark,
              ),
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              label: Text(
                completed ? 'Repasar clase del Prof. Memo' : 'Entrar a clase',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
