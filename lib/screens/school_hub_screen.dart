/// Catálogo principal de la sección **Escuela** con filtro por temática.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_icons.dart';
import '../core/theme/app_theme.dart';
import '../models/school_lesson.dart';
import '../state/memorix_store.dart';
import '../widgets/confirm_dialogs.dart';
import '../widgets/memi_mascot.dart';
import 'professor_classroom_screen.dart';

/// Pantalla principal de la sección **Escuela** de Memorix.
///
/// Muestra las clases narradas por el *Prof. Memo* (tanto las 19 precargadas
/// de ejemplo como las creadas por el usuario), permite filtrarlas por temática,
/// inspeccionar su JSON, editarlas o entrar al aula animada con Flutter Flame.
///
/// Utiliza [CustomScrollView] con [SliverGrid] (carga perezosa) y contenedores
/// [Wrap]/[Flexible] para evitar desbordamientos en pantallas estrechas y
/// renderizar iconos y tarjetas al instante.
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
        title: Text(
          'JSON · ${lesson.title}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Calculamos el padding horizontal centrado para un ancho máximo de 1080px.
          const maxContentWidth = 1080.0;
          final availableWidth = constraints.maxWidth;
          final horizontalPad = availableWidth > maxContentWidth + 40
              ? (availableWidth - maxContentWidth) / 2
              : 16.0;
          final contentWidth = availableWidth - horizontalPad * 2;
          final crossAxisCount = contentWidth >= 780 ? 2 : 1;
          // Altura generosa adaptativa para evitar desbordamiento vertical en anchos reducidos.
          final cardHeight = contentWidth < 380 ? 286.0 : 254.0;

          return CustomScrollView(
            slivers: [
              // Cabecera heroica y barra de filtros por temática.
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPad,
                  20,
                  horizontalPad,
                  18,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SchoolHeroBanner(
                        totalLessons: allLessons.length,
                        onCreateLesson: () => widget.onCreateOrEditLesson(null),
                        onQuickStart: allLessons.isEmpty
                            ? null
                            : () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ProfessorClassroomScreen(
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
                            '¡Memi ya tiene puesto su birrete! Puedes abrir cualquier clase o editar sus diálogos y animaciones.',
                      ),
                      const SizedBox(height: 16),

                      // Filtros horizontales con desplazamiento suave.
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: const Text('Todas las temáticas'),
                                selected: _selectedCategoryFilter == 'all',
                                onSelected: (_) => setState(
                                  () => _selectedCategoryFilter = 'all',
                                ),
                              ),
                            ),
                            ...store.categories.map((cat) {
                              final selected =
                                  _selectedCategoryFilter == cat.id;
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
                                  onSelected: (_) => setState(
                                    () => _selectedCategoryFilter = cat.id,
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Estado vacío o cuadrícula perezosa (SliverGrid) de clases.
              if (filteredLessons.isEmpty)
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                  sliver: SliverToBoxAdapter(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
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
                              textAlign: TextAlign.center,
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
                              onPressed: () =>
                                  widget.onCreateOrEditLesson(null),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Crear clase'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else
                // SliverGrid construye solo las tarjetas visibles en pantalla
                // evitando picos de carga de iconos cuando hay 19+ clases.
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
                          onDelete: () async {
                            final ok = await showDoubleConfirmDeleteDialog(
                              context,
                              itemLabel: lesson.title,
                              warningDetail:
                                  'Se eliminarán sus ${lesson.dialogues.length} diálogos del profesor.',
                            );
                            if (ok) {
                              await store.deleteCustomSchoolLesson(lesson.id);
                            }
                          },
                        );
                      },
                      childCount: filteredLessons.length,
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
  }
}

/// Banner heroico superior de la sección Escuela protegido contra desbordamientos
/// mediante [Wrap] para adaptarse desde pantallas de 320px hasta escritorio ancho.
class _SchoolHeroBanner extends StatelessWidget {
  const _SchoolHeroBanner({
    required this.totalLessons,
    required this.onCreateLesson,
    required this.onQuickStart,
  });

  final int totalLessons;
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
          // Usamos Wrap en lugar de Row+Spacer para que nunca desborde al reducir el ancho.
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
                        'ESCUELA · FLAME ANIMADO',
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
                  '$totalLessons clases disponibles',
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
            'Aprende con el Prof. Memo',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Explicaciones interactivas con 40 animaciones en Flame y diálogos paso a paso antes de repasar tus tarjetas y minijuegos.',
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
    final moods = lesson.dialogues.map((d) => d.animation).toSet().take(3);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenClass,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Fila superior blindada con Expanded/Wrap para que nunca desborde.
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          '${lesson.dialogues.length} diálogos',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (completed)
                          const Icon(
                            Icons.verified_rounded,
                            size: 16,
                            color: AppTheme.accentMint,
                          ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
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
              const SizedBox(height: 8),
              Text(
                lesson.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 4),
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
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Mostramos hasta 3 insignias de animaciones en una sola fila con clip seguro.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: moods.map((m) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Container(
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
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),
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
