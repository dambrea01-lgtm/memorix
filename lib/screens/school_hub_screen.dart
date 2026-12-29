/// Catálogo principal de la sección **Escuela** con filtro por temática.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_icons.dart';
import '../core/theme/app_theme.dart';
import '../models/school_lesson.dart';
import '../state/memorix_store.dart';
import 'professor_classroom_screen.dart';

/// Pantalla principal de la sección **Escuela** de Memorix.
///
/// Muestra las clases narradas por el *Prof. Memo* (tanto las 19 precargadas
/// de ejemplo como las creadas por el usuario), permite filtrarlas por temática,
/// inspeccionar su JSON, editarlas o entrar al aula animada con Flutter Flame.
class SchoolHubScreen extends StatefulWidget {
  /// Crea el catálogo de clases de la Escuela conectado a [store].
  const SchoolHubScreen({
    super.key,
    required this.store,
    required this.onCreateOrEditLesson,
  });

  /// Estado global con las clases escolares y temáticas disponibles.
  final MemorixStore store;

  /// Callback para abrir el Editor en modo Escuela (nueva clase o edición).
  final void Function(SchoolLesson? lesson) onCreateOrEditLesson;

  @override
  State<SchoolHubScreen> createState() => _SchoolHubScreenState();
}

/// Estado de [SchoolHubScreen] que gestiona el filtro activo por temática.
class _SchoolHubScreenState extends State<SchoolHubScreen> {
  /// `'all'` muestra todas las clases o el `categoryId` de la temática elegida.
  String _selectedCategoryFilter = 'all';

  /// Muestra un modal con el JSON portable de [lesson] y opción de copiarlo.
  void _showLessonJsonDialog(SchoolLesson lesson) {
    final pretty = lesson.toPrettyPortableJson();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('JSON · ${lesson.title}'),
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
                const SnackBar(content: Text('JSON de clase copiado al portapapeles.')),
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

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final allLessons = store.schoolLessons;
    final filteredLessons = _selectedCategoryFilter == 'all'
        ? allLessons
        : allLessons
            .where((l) => l.categoryId == _selectedCategoryFilter)
            .toList();

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              // Modern animated-feel Hero Banner
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF0F172A),
                      Color(0xFF312E81),
                      Color(0xFF4F46E5),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF312E81).withValues(alpha: 0.28),
                      blurRadius: 28,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 14,
                                color: Color(0xFFFDE047),
                              ),
                              SizedBox(width: 6),
                              Text(
                                'ESCUELA MEMORIX · FLAME ANIMADO',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.accentMint.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${allLessons.length} clases disponibles',
                            style: const TextStyle(
                              color: Color(0xFF6EE7B7),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Aprende con el Prof. Memo',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Explicaciones interactivas con animaciones en Flame y diálogos paso a paso antes de repasar tus tarjetas y minijuegos.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 14.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => widget.onCreateOrEditLesson(null),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.primaryDark,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 13,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.add_comment_rounded, size: 18),
                          label: const Text(
                            'Crear clase de Escuela',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (allLessons.isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ProfessorClassroomScreen(
                                    store: store,
                                    lesson: allLessons.first,
                                  ),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.4),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
                            label: const Text(
                              'Probar aula ahora',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Category filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('Todas las temáticas'),
                        selected: _selectedCategoryFilter == 'all',
                        onSelected: (_) =>
                            setState(() => _selectedCategoryFilter = 'all'),
                      ),
                    ),
                    ...store.categories.map((cat) {
                      final selected = _selectedCategoryFilter == cat.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          avatar: Icon(
                            AppIcons.fromKey(cat.icon),
                            size: 16,
                            color: selected
                                ? AppTheme.primary
                                : AppIcons.colorFromHex(cat.colorHex),
                          ),
                          label: Text(cat.title),
                          selected: selected,
                          onSelected: (_) =>
                              setState(() => _selectedCategoryFilter = cat.id),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              if (filteredLessons.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.school_outlined,
                          size: 48,
                          color: AppTheme.textMuted,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Aún no hay clases del profesor para esta temática.',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Crea tu primera clase con diálogos y animaciones divertidas desde el Editor.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.textMuted),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => widget.onCreateOrEditLesson(null),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Crear clase'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 860 ? 2 : 1;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filteredLessons.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        mainAxisExtent: 238,
                      ),
                      itemBuilder: (context, index) {
                        final lesson = filteredLessons[index];
                        final cat = store.categoryById(lesson.categoryId);
                        final accent = AppIcons.colorFromHex(
                          cat?.colorHex ?? '#6C63FF',
                        );
                        final completed =
                            store.profile.completedTopicIds.contains(lesson.id);

                        return _LessonCard(
                          lesson: lesson,
                          categoryTitle: cat?.title ?? 'General',
                          accent: accent,
                          completed: completed,
                          onOpenClass: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ProfessorClassroomScreen(
                                  store: store,
                                  lesson: lesson,
                                ),
                              ),
                            );
                          },
                          onEdit: () => widget.onCreateOrEditLesson(lesson),
                          onViewJson: () => _showLessonJsonDialog(lesson),
                          onDelete: lesson.isCustom
                              ? () => store.deleteCustomSchoolLesson(lesson.id)
                              : null,
                        );
                      },
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta resumen de una clase de Escuela con insignias de animaciones y acciones.
class _LessonCard extends StatelessWidget {
  const _LessonCard({
    required this.lesson,
    required this.categoryTitle,
    required this.accent,
    required this.completed,
    required this.onOpenClass,
    required this.onEdit,
    required this.onViewJson,
    this.onDelete,
  });

  final SchoolLesson lesson;
  final String categoryTitle;
  final Color accent;
  final bool completed;
  final VoidCallback onOpenClass;
  final VoidCallback onEdit;
  final VoidCallback onViewJson;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final moods = lesson.dialogues.map((d) => d.animation).toSet().take(4);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenClass,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      categoryTitle,
                      style: TextStyle(
                        color: accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${lesson.dialogues.length} diálogos',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (completed) ...[
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.verified_rounded,
                      size: 16,
                      color: AppTheme.accentMint,
                    ),
                  ],
                  const Spacer(),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    onSelected: (action) {
                      if (action == 'edit') onEdit();
                      if (action == 'json') onViewJson();
                      if (action == 'delete') onDelete?.call();
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Editar clase'),
                      ),
                      const PopupMenuItem(
                        value: 'json',
                        child: Text('Ver / Copiar JSON'),
                      ),
                      if (onDelete != null)
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            'Eliminar clase',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                lesson.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 5),
              Expanded(
                child: Text(
                  lesson.description.isEmpty
                      ? 'Clase interactiva narrada por ${lesson.professorName}.'
                      : lesson.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textMuted,
                    height: 1.38,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: moods.map((m) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: m.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(m.icon, size: 12, color: m.color),
                        const SizedBox(width: 4),
                        Text(
                          m.label,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: m.color,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onOpenClass,
                  style: FilledButton.styleFrom(backgroundColor: accent),
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: const Text('Entrar a clase'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
