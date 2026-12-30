/// Pantalla principal de la sección **Escuela** orientada por asignaturas.
///
/// Presenta un buscador creativo de asignaturas (mostrando todas cuando está
/// vacío) y botones visuales con los sprites creativos de cada asignatura. Al
/// tocar una asignatura se accede a sus temarios y clases del Prof. Memo sin
/// ocultar la barra de navegación inferior.
library;

import 'package:flutter/material.dart';

import '../core/constants/app_icons.dart';
import '../core/theme/app_theme.dart';
import '../models/school_lesson.dart';
import '../models/study_category.dart';
import '../state/memorix_store.dart';
import '../widgets/memi_mascot.dart';
import '../widgets/subject_sprite_icon.dart';
import 'professor_classroom_screen.dart';
import 'school_subject_lessons_screen.dart';

/// Catálogo principal de **Asignaturas** dentro de la sección **Escuela**.
///
/// En lugar de mezclar todas las clases sueltas en la portada, muestra cada
/// asignatura identificada con su sprite creativo multicolor y su progreso de
/// clases completadas. Al pulsar una asignatura se abre [SchoolSubjectLessonsScreen]
/// dentro del navegador anidado de Escuela.
class SchoolHubScreen extends StatefulWidget {
  /// Crea la portada de Escuela conectada al [store] global.
  const SchoolHubScreen({
    super.key,
    required this.store,
    required this.onCreateOrEditLesson,
  });

  /// Estado global con las asignaturas, temarios y clases disponibles.
  final MemorixStore store;

  /// Callback para abrir el Editor en modo Escuela (nueva clase o edición).
  final void Function(
    SchoolLesson? lesson, {
    String? categoryId,
    String? topicId,
  }) onCreateOrEditLesson;

  @override
  State<SchoolHubScreen> createState() => _SchoolHubScreenState();
}

/// Estado de [SchoolHubScreen] que controla el buscador creativo de asignaturas.
class _SchoolHubScreenState extends State<SchoolHubScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// Abre la pantalla interior de temarios y clases de [category] manteniendo
  /// siempre visible la barra de navegación inferior.
  void _openSubject(StudyCategory category) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SchoolSubjectLessonsScreen(
          store: widget.store,
          categoryId: category.id,
          onCreateOrEditLesson: widget.onCreateOrEditLesson,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final allLessons = store.schoolLessons;
        final completedLessonsTotal = allLessons
            .where((l) => store.profile.isLessonCompleted(l.id))
            .length;

        // Si el buscador está vacío se muestran todas las asignaturas.
        final query = _searchQuery.trim().toLowerCase();
        final filteredCategories = store.categories.where((cat) {
          if (query.isEmpty) return true;
          if (cat.title.toLowerCase().contains(query)) return true;
          if (cat.description.toLowerCase().contains(query)) return true;
          return cat.topics.any((t) => t.title.toLowerCase().contains(query));
        }).toList();

        return SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              const maxContentWidth = 1080.0;
              final availableWidth = constraints.maxWidth;
              final horizontalPad = availableWidth > maxContentWidth + 40
                  ? (availableWidth - maxContentWidth) / 2
                  : 16.0;
              final contentWidth = availableWidth - horizontalPad * 2;
              final crossAxisCount = contentWidth >= 880
                  ? 3
                  : contentWidth >= 560
                      ? 2
                      : 1;
              final cardHeight = contentWidth < 360 ? 222.0 : 206.0;

              return CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPad,
                      20,
                      horizontalPad,
                      16,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SchoolHeroBanner(
                            totalLessons: allLessons.length,
                            completedLessons: completedLessonsTotal,
                            onCreateLesson: () =>
                                widget.onCreateOrEditLesson(null),
                            onQuickStart: allLessons.isEmpty
                                ? null
                                : () {
                                    Navigator.of(
                                      context,
                                      rootNavigator: true,
                                    ).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            ProfessorClassroomScreen(
                                          store: store,
                                          lesson: allLessons.first,
                                        ),
                                      ),
                                    );
                                  },
                          ),
                          const SizedBox(height: 14),
                          const MemiCompanionBar(
                            mood: MemiMood.listening,
                            message:
                                '¡Elige una asignatura para ver todos sus temas y entrar a las clases del Prof. Memo (¡ahora con 50 animaciones y apariciones mías!).',
                          ),
                          const SizedBox(height: 16),

                          // Buscador creativo de asignaturas (reemplaza los chips de filtro).
                          _CreativeSubjectSearchBar(
                            controller: _searchCtrl,
                            query: _searchQuery,
                            matchCount: filteredCategories.length,
                            totalCount: store.categories.length,
                            onChanged: (v) => setState(() => _searchQuery = v),
                            onClear: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                          ),
                          const SizedBox(height: 16),

                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Asignaturas en la Escuela',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${filteredCategories.length} asignaturas',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (filteredCategories.isEmpty)
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                      sliver: SliverToBoxAdapter(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.search_off_rounded,
                                  size: 46,
                                  color: AppTheme.textMuted,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  query.isEmpty
                                      ? 'Todavía no tienes asignaturas creadas.'
                                      : 'No encontramos ninguna asignatura para "$_searchQuery".',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                if (query.isNotEmpty)
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: const Text('Ver todas las asignaturas'),
                                  )
                                else
                                  FilledButton.icon(
                                    onPressed: () =>
                                        widget.onCreateOrEditLesson(null),
                                    icon: const Icon(Icons.add_rounded),
                                    label: const Text('Crear primera clase'),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    // Cuadrícula perezosa de botones de Asignatura con sprite creativo.
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPad,
                        0,
                        horizontalPad,
                        32,
                      ),
                      sliver: SliverGrid(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final cat = filteredCategories[index];
                            final lessons = store.lessonsForCategory(cat.id);
                            final doneCount = lessons
                                .where(
                                  (l) => store.profile.isLessonCompleted(l.id),
                                )
                                .length;

                            return _SchoolSubjectCard(
                              category: cat,
                              lessonsCount: lessons.length,
                              completedLessonsCount: doneCount,
                              onTap: () => _openSubject(cat),
                            );
                          },
                          childCount: filteredCategories.length,
                        ),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          mainAxisExtent: cardHeight,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

/// Buscador creativo de asignaturas con borde luminoso, icono animado y contador.
class _CreativeSubjectSearchBar extends StatelessWidget {
  const _CreativeSubjectSearchBar({
    required this.controller,
    required this.query,
    required this.matchCount,
    required this.totalCount,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String query;
  final int matchCount;
  final int totalCount;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final hasQuery = query.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: hasQuery
              ? [
                  AppTheme.primary.withValues(alpha: 0.16),
                  const Color(0xFF06B6D4).withValues(alpha: 0.14),
                ]
              : [
                  AppTheme.primary.withValues(alpha: 0.08),
                  const Color(0xFF7C3AED).withValues(alpha: 0.06),
                ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: hasQuery
              ? AppTheme.primary.withValues(alpha: 0.55)
              : AppTheme.border,
          width: hasQuery ? 1.6 : 1,
        ),
      ),
      child: Column(
        children: [
          TextField(
            controller: controller,
            onChanged: onChanged,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppTheme.surface,
              hintText: 'Buscar tu asignatura (Astronomía, Cocina...)',
              prefixIcon: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primary, Color(0xFF7C3AED)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.search_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              suffixIcon: hasQuery
                  ? IconButton(
                      tooltip: 'Limpiar búsqueda',
                      onPressed: onClear,
                      icon: const Icon(Icons.close_rounded),
                    )
                  : const Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: AppTheme.primary,
                        size: 18,
                      ),
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
          if (hasQuery)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 2),
              child: Row(
                children: [
                  const Icon(
                    Icons.filter_alt_rounded,
                    size: 14,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Mostrando $matchCount de $totalCount asignaturas',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Banner heroico superior de la sección Escuela protegido contra desbordamientos.
class _SchoolHeroBanner extends StatelessWidget {
  const _SchoolHeroBanner({
    required this.totalLessons,
    required this.completedLessons,
    required this.onCreateLesson,
    required this.onQuickStart,
  });

  final int totalLessons;
  final int completedLessons;
  final VoidCallback onCreateLesson;
  final VoidCallback? onQuickStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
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
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF312E81).withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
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
                    Flexible(
                      child: Text(
                        'ESCUELA · 50 ANIMACIONES',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.accentMint.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$completedLessons/$totalLessons clases leídas',
                  style: const TextStyle(
                    color: Color(0xFF6EE7B7),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Aprende con el Prof. Memo y Memi',
            style: TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Toca cualquier asignatura para entrar en sus temarios con clases animadas en Flutter Flame y diálogos paso a paso.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: onCreateLesson,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.primaryDark,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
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
              if (onQuickStart != null)
                OutlinedButton.icon(
                  onPressed: onQuickStart,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.4),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(
                    Icons.play_circle_outline_rounded,
                    size: 18,
                  ),
                  label: const Text(
                    'Probar aula ahora',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tarjeta-botón visual de una **Asignatura** en la portada de la Escuela.
///
/// Muestra el sprite creativo multicolor de la asignatura, su título, un resumen
/// de cuántos temarios y clases del Prof. Memo tiene y su progreso de lectura.
class _SchoolSubjectCard extends StatelessWidget {
  const _SchoolSubjectCard({
    required this.category,
    required this.lessonsCount,
    required this.completedLessonsCount,
    required this.onTap,
  });

  final StudyCategory category;
  final int lessonsCount;
  final int completedLessonsCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AppIcons.colorFromHex(category.colorHex);
    final allDone = lessonsCount > 0 && completedLessonsCount >= lessonsCount;
    final progress =
        lessonsCount == 0 ? 0.0 : completedLessonsCount / lessonsCount;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SubjectSpriteIcon(
                    iconKey: category.icon,
                    colorHex: category.colorHex,
                    size: 50,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.textPrimary,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${category.topics.length} temarios',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 15,
                    color: AppTheme.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Text(
                  category.description.isEmpty
                      ? 'Explora los temarios y clases animadas de ${category.title}.'
                      : category.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textMuted,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: allDone
                            ? AppTheme.accentMint.withValues(alpha: 0.14)
                            : lessonsCount > 0
                                ? accent.withValues(alpha: 0.12)
                                : AppTheme.background,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            allDone
                                ? Icons.verified_rounded
                                : lessonsCount > 0
                                    ? Icons.school_rounded
                                    : Icons.add_comment_outlined,
                            size: 13.5,
                            color: allDone
                                ? AppTheme.accentMint
                                : lessonsCount > 0
                                    ? accent
                                    : AppTheme.textMuted,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              allDone
                                  ? 'Todas las clases leídas ✔'
                                  : lessonsCount > 0
                                      ? '$completedLessonsCount/$lessonsCount clases leídas'
                                      : 'Sin clases aún · pulsa para crear',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: allDone
                                    ? AppTheme.accentMint
                                    : lessonsCount > 0
                                        ? accent
                                        : AppTheme.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: AppTheme.background,
                  color: allDone ? AppTheme.accentMint : accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
