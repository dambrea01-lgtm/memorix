/// Pantalla principal unificada de **Asignaturas** (Tarjetas + Clases del Profesor Memo).
library;

import 'package:flutter/material.dart';

import '../core/constants/app_icons.dart';
import '../core/theme/app_theme.dart';
import '../models/school_lesson.dart';
import '../models/study_category.dart';
import '../models/study_topic.dart';
import '../models/user_profile.dart';
import '../state/memorix_store.dart';
import '../widgets/memi_mascot.dart';
import '../widgets/student_top_status_bar.dart';
import '../widgets/subject_sprite_icon.dart';
import 'category_detail_screen.dart';

/// Portada unificada de **Asignaturas** de **Memorix**.
///
/// Combina en un solo espacio el acceso a tus **Tarjetas de estudio**, las
/// **Clases animadas del Profesor Memo** y el avance en los **Juegos**. Incluye:
/// - Cabecera superior creativa ([StudentTopStatusBar]) con el nick del
///   estudiante, barra de progreso y número de nivel.
/// - Buscador creativo de asignaturas (muestra todas cuando está vacío).
/// - Cuadrícula de asignaturas con los **30 sprites creativos de colores**.
class CategoriesScreen extends StatefulWidget {
  /// Crea la portada unificada de asignaturas con accesos al Editor y a Juegos.
  const CategoriesScreen({
    super.key,
    required this.store,
    required this.onOpenEditor,
    required this.onOpenSchoolEditor,
    required this.onOpenGames,
  });

  /// Almacén global de asignaturas, clases y progreso del estudiante.
  final MemorixStore store;

  /// Callback para abrir el Editor en modo Tarjetas.
  final void Function(StudyTopic? topic, {String? categoryId}) onOpenEditor;

  /// Callback para abrir el Editor en modo Clases del Profesor Memo.
  final void Function(
    SchoolLesson? lesson, {
    String? categoryId,
    String? topicId,
  }) onOpenSchoolEditor;

  /// Callback para saltar a la pestaña de Juegos.
  final VoidCallback onOpenGames;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

/// Estado interno de [CategoriesScreen] encargado del buscador, contraer/desplegar y creación.
class _CategoriesScreenState extends State<CategoriesScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  /// Identificadores de asignaturas actualmente desplegadas (por defecto todas contraídas).
  final Set<String> _expandedCategoryIds = {};

  /// Alterna el estado contraído/desplegado de una asignatura concreta [categoryId].
  void _toggleCategoryCollapsed(String categoryId) {
    setState(() {
      if (_expandedCategoryIds.contains(categoryId)) {
        _expandedCategoryIds.remove(categoryId);
      } else {
        _expandedCategoryIds.add(categoryId);
      }
    });
  }

  /// Despliega todas las asignaturas visibles o las contrae todas si ya estaban desplegadas.
  void _toggleAllCategories(List<StudyCategory> categories) {
    final allExpanded = categories.isNotEmpty &&
        categories.every((c) => _expandedCategoryIds.contains(c.id));
    setState(() {
      if (allExpanded) {
        _expandedCategoryIds.clear();
      } else {
        _expandedCategoryIds
          ..clear()
          ..addAll(categories.map((c) => c.id));
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// Muestra un diálogo modal para crear una asignatura personalizada eligiendo
  /// uno de los **30 sprites creativos de colores** de [AppIcons.sprites].
  Future<void> _showCreateCategoryDialog() async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var selectedIcon = 'school';
    var selectedColor = AppIcons.spriteForKey(selectedIcon).defaultColorHex;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Nueva asignatura'),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SubjectSpriteIcon(
                        iconKey: selectedIcon,
                        colorHex: selectedColor,
                        size: 52,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: titleCtrl,
                          autofocus: true,
                          decoration: const InputDecoration(
                            labelText: 'Nombre de la asignatura *',
                            hintText: 'Ej: SQL, Historia, Química...',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Descripción breve',
                      hintText: '¿Qué conceptos vas a memorizar aquí?',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Elige un sprite creativo (${AppIcons.sprites.length} disponibles)',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppIcons.sprites.map((spec) {
                      final isSelected = selectedIcon == spec.key;
                      return Tooltip(
                        message: spec.label,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => setDialogState(() {
                            selectedIcon = spec.key;
                            selectedColor = spec.defaultColorHex;
                          }),
                          child: SubjectSpriteIcon(
                            iconKey: spec.key,
                            size: 42,
                            selected: isSelected,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Ajustar color (opcional)',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: AppIcons.colorPaletteHex.map((hex) {
                      final color = AppIcons.colorFromHex(hex);
                      final isSelected = selectedColor == hex;
                      return GestureDetector(
                        onTap: () => setDialogState(() => selectedColor = hex),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(
                                    color: AppTheme.textPrimary,
                                    width: 3,
                                  )
                                : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx, true);
              },
              child: const Text('Crear asignatura'),
            ),
          ],
        ),
      ),
    );

    if (created == true && titleCtrl.text.trim().isNotEmpty) {
      await widget.store.createCategory(
        title: titleCtrl.text.trim(),
        description: descCtrl.text.trim(),
        icon: selectedIcon,
        colorHex: selectedColor,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Asignatura "${titleCtrl.text.trim()}" creada.'),
          ),
        );
      }
    }
    titleCtrl.dispose();
    descCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final query = _searchQuery.trim().toLowerCase();
        final filtered = store.categories.where((cat) {
          if (query.isEmpty) return true;
          if (cat.title.toLowerCase().contains(query)) return true;
          if (cat.description.toLowerCase().contains(query)) return true;
          return cat.topics.any((t) => t.title.toLowerCase().contains(query));
        }).toList();

        return SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1080),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Cabecera creativa con nick del estudiante, progreso y nivel.
                          StudentTopStatusBar(
                            profile: store.profile,
                            fallbackTitle: 'Memorix · Tus Asignaturas',
                            subtitle:
                                '${store.categories.length} asignaturas · ${store.totalCardsCount} tarjetas',
                          ),
                          const SizedBox(height: 12),

                          // Accesos rápidos compactos para crear contenido.
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: _showCreateCategoryDialog,
                                icon: const Icon(
                                  Icons.create_new_folder_outlined,
                                  size: 18,
                                ),
                                label: const Text('Nueva asignatura'),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () => widget.onOpenEditor(null),
                                icon: const Icon(Icons.style_rounded, size: 18),
                                label: const Text('Crear tarjetas'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () =>
                                    widget.onOpenSchoolEditor(null),
                                icon:
                                    const Icon(Icons.school_rounded, size: 18),
                                label: const Text('Clase Profesor Memo'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          MemiCompanionBar(
                            mood: store.hasPlayableTopics
                                ? MemiMood.studying
                                : MemiMood.emptyAlert,
                            message: store.hasPlayableTopics
                                ? '¡Todo en un solo lugar! Entra en una asignatura para estudiar tarjetas, jugar y asistir a las clases del Profesor Memo.'
                                : 'Aún no tienes tarjetas creadas. Crea tu primera asignatura o añade un temario para empezar.',
                          ),
                          const SizedBox(height: 14),

                          // Buscador creativo de asignaturas (muestra todas cuando está vacío).
                          _CreativeSubjectSearchBar(
                            controller: _searchCtrl,
                            query: _searchQuery,
                            matchCount: filtered.length,
                            totalCount: store.categories.length,
                            onChanged: (v) => setState(() => _searchQuery = v),
                            onClear: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                          ),
                          const SizedBox(height: 18),

                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Elige una asignatura (${filtered.length})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              if (filtered.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Builder(
                                  builder: (context) {
                                    final allExpanded = filtered.every(
                                      (c) =>
                                          _expandedCategoryIds.contains(c.id),
                                    );
                                    return FilledButton.tonalIcon(
                                      onPressed: () =>
                                          _toggleAllCategories(filtered),
                                      style: FilledButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                      ),
                                      icon: Icon(
                                        allExpanded
                                            ? Icons.unfold_less_rounded
                                            : Icons.unfold_more_rounded,
                                        size: 17,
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
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (filtered.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1080),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.search_off_rounded,
                                  size: 44,
                                  color: AppTheme.textMuted,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  query.isEmpty
                                      ? 'Todavía no tienes asignaturas creadas.'
                                      : 'No encontramos asignaturas para "$_searchQuery".',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (query.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: const Text('Ver todas'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1080),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final crossAxisCount = constraints.maxWidth >= 900
                                ? 3
                                : constraints.maxWidth >= 580
                                    ? 2
                                    : 1;
                            const spacing = 14.0;
                            final cardWidth = (constraints.maxWidth -
                                    spacing * (crossAxisCount - 1)) /
                                crossAxisCount;

                            return Wrap(
                              spacing: spacing,
                              runSpacing: 12,
                              children: List.generate(filtered.length, (index) {
                                final category = filtered[index];
                                final catLessons =
                                    store.lessonsForCategory(category.id);
                                final isCollapsed = !_expandedCategoryIds
                                    .contains(category.id);

                                return SizedBox(
                                  width: cardWidth,
                                  child: _CategoryCard(
                                    category: category,
                                    profile: store.profile,
                                    lessonsCount: catLessons.length,
                                    completedLessonsCount: catLessons
                                        .where(
                                          (l) => store.profile
                                              .isLessonCompleted(l.id),
                                        )
                                        .length,
                                    isCollapsed: isCollapsed,
                                    onToggleCollapse: () =>
                                        _toggleCategoryCollapsed(category.id),
                                    onTap: () {
                                      store.selectCategory(category.id);
                                      // Navegamos en el Navigator anidado para mantener
                                      // siempre visible la barra de navegación inferior.
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => CategoryDetailScreen(
                                            store: store,
                                            categoryId: category.id,
                                            onEditTopic: (
                                              topic, {
                                              String? categoryId,
                                            }) {
                                              widget.onOpenEditor(
                                                topic,
                                                categoryId:
                                                    categoryId ?? category.id,
                                              );
                                            },
                                            onCreateOrEditLesson: (
                                              lesson, {
                                              String? categoryId,
                                              String? topicId,
                                            }) {
                                              widget.onOpenSchoolEditor(
                                                lesson,
                                                categoryId:
                                                    categoryId ?? category.id,
                                                topicId: topicId,
                                              );
                                            },
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                );
                              }),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Buscador creativo de asignaturas con borde suave y contador de coincidencias.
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

/// Tarjeta visual de una asignatura con su propia tonalidad suave de color
/// pastel (diferente por asignatura), sprite creativo, modo contraído/desplegado
/// e indicadores de avance.
class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.profile,
    required this.lessonsCount,
    required this.completedLessonsCount,
    required this.isCollapsed,
    required this.onToggleCollapse,
    required this.onTap,
  });

  final StudyCategory category;
  final UserProfile profile;
  final int lessonsCount;
  final int completedLessonsCount;
  final bool isCollapsed;
  final VoidCallback onToggleCollapse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AppIcons.colorFromHex(category.colorHex);
    final spriteSpec = AppIcons.spriteForKey(category.icon);
    final secondaryAccent = AppIcons.colorFromHex(spriteSpec.secondaryColorHex);

    // Tonalidad suave pastel única derivada de los colores propios de la asignatura.
    final pastelStart = Color.lerp(Colors.white, accent, 0.16)!;
    final pastelEnd = Color.lerp(Colors.white, secondaryAccent, 0.10)!;

    final reviewedTopicsCount = category.topics
        .where((t) => profile.isFlashcardsCompleted(t.id))
        .length;
    final playedGamesTopicsCount = category.topics
        .where((t) => profile.gamesCompletedCountForTopic(t.id) > 0)
        .length;
    final vaultCardsCount = category.topics
        .expand((t) => t.cards)
        .where((c) => c.isInVault)
        .length;
    final hasAnyCards = category.totalCards > 0;
    final hasAnyPlayableGames = category.topics.any(
      (t) => t.cards.length >= CategoryDetailScreen.minCardsForGames,
    );
    final hasAnyLessons = lessonsCount > 0;
    final totalUnits = category.topics.length + lessonsCount;
    final doneUnits = reviewedTopicsCount + completedLessonsCount;
    final progress =
        totalUnits == 0 ? 0.0 : (doneUnits / totalUnits).clamp(0.0, 1.0);
    final allReviewed = category.topics.isNotEmpty &&
        reviewedTopicsCount == category.topics.length;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [pastelStart, pastelEnd],
        ),
        borderRadius: BorderRadius.circular(isCollapsed ? 18 : 22),
        border: Border.all(
          color: accent.withValues(alpha: 0.34),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.12),
            blurRadius: isCollapsed ? 10 : 16,
            offset: Offset(0, isCollapsed ? 4 : 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(isCollapsed ? 18 : 22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              // Destello circular pastel decorativo en la esquina superior derecha.
              Positioned(
                top: -28,
                right: -24,
                child: Container(
                  width: 98,
                  height: 98,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.10),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(isCollapsed ? 12 : 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SubjectSpriteIcon(
                          iconKey: category.icon,
                          colorHex: category.colorHex,
                          size: isCollapsed ? 42 : 48,
                        ),
                        const SizedBox(width: 12),
                        if (isCollapsed)
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  category.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Wrap(
                                  spacing: 5,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    _SubjectStatusIconDot(
                                      icon: Icons.style_rounded,
                                      active: hasAnyCards,
                                      activeColor: const Color(0xFF0284C7),
                                      tooltip: hasAnyCards
                                          ? '${category.totalCards} tarjetas'
                                          : 'Sin tarjetas',
                                    ),
                                    _SubjectStatusIconDot(
                                      icon: Icons.sports_esports_rounded,
                                      active: hasAnyPlayableGames,
                                      activeColor: const Color(0xFFE11D48),
                                      tooltip: hasAnyPlayableGames
                                          ? 'Juegos disponibles'
                                          : 'Faltan tarjetas para jugar',
                                    ),
                                    _SubjectStatusIconDot(
                                      icon: Icons.school_rounded,
                                      active: hasAnyLessons,
                                      activeColor: const Color(0xFF4F46E5),
                                      tooltip: hasAnyLessons
                                          ? '$lessonsCount clases del Profesor Memo'
                                          : 'Sin clases del Profesor Memo',
                                    ),
                                    if (vaultCardsCount > 0)
                                      _SubjectStatusIconDot(
                                        icon: Icons.inventory_2_rounded,
                                        active: true,
                                        activeColor: const Color(0xFFD97706),
                                        tooltip: 'Baúl ($vaultCardsCount)',
                                      ),
                                    Text(
                                      '${category.topics.length} temas',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: accent,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )
                        else ...[
                          const Spacer(),
                          if (vaultCardsCount > 0) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(0xFFF59E0B),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.inventory_2_rounded,
                                    size: 12.5,
                                    color: Color(0xFFB45309),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Baúl $vaultCardsCount',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF78350F),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                          ] else if (allReviewed) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified_rounded,
                                    size: 13,
                                    color: AppTheme.accentMint,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Repasada',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.accentMint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                          ],
                        ],
                        IconButton(
                          tooltip: isCollapsed
                              ? 'Desplegar asignatura'
                              : 'Contraer asignatura',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 30,
                            minHeight: 30,
                          ),
                          onPressed: onToggleCollapse,
                          icon: AnimatedRotation(
                            turns: isCollapsed ? 0.0 : 0.5,
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 20,
                              color: accent.withValues(alpha: 0.85),
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 14,
                          color: accent.withValues(alpha: 0.8),
                        ),
                      ],
                    ),
                    AnimatedCrossFade(
                      duration: const Duration(milliseconds: 220),
                      crossFadeState: isCollapsed
                          ? CrossFadeState.showFirst
                          : CrossFadeState.showSecond,
                      firstChild: const SizedBox.shrink(),
                      secondChild: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 12),
                          Text(
                            category.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            category.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color:
                                  AppTheme.textPrimary.withValues(alpha: 0.72),
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              _MiniBadge(
                                icon: Icons.style_outlined,
                                label: '${category.totalCards} tarjetas',
                                color: accent,
                              ),
                              _MiniBadge(
                                icon: Icons.sports_esports_outlined,
                                label:
                                    '$playedGamesTopicsCount/${category.topics.length} juegos',
                                color: playedGamesTopicsCount > 0
                                    ? AppTheme.accentMint
                                    : AppTheme.textPrimary
                                        .withValues(alpha: 0.62),
                              ),
                              if (lessonsCount > 0)
                                _MiniBadge(
                                  icon: Icons.school_outlined,
                                  label:
                                      '$completedLessonsCount/$lessonsCount clases',
                                  color: completedLessonsCount > 0
                                      ? const Color(0xFF7C3AED)
                                      : AppTheme.textPrimary
                                          .withValues(alpha: 0.62),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 6,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.72),
                              color: allReviewed ? AppTheme.accentMint : accent,
                            ),
                          ),
                        ],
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

/// Icono compacto mostrado en la vista contraída de una asignatura para señalar
/// qué categorías (*Tarjetas*, *Juegos*, *Profesor Memo*, *Baúl*) están activas.
class _SubjectStatusIconDot extends StatelessWidget {
  const _SubjectStatusIconDot({
    required this.icon,
    required this.active,
    required this.activeColor,
    required this.tooltip,
  });

  final IconData icon;
  final bool active;
  final Color activeColor;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final color = active ? activeColor : AppTheme.textMuted.withValues(alpha: 0.45);
    return Tooltip(
      message: tooltip,
      child: Container(
        width: 24,
        height: 22,
        decoration: BoxDecoration(
          color: active
              ? Colors.white.withValues(alpha: 0.85)
              : Colors.white.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: active ? color.withValues(alpha: 0.45) : AppTheme.border,
          ),
        ),
        child: Icon(icon, size: 13, color: color),
      ),
    );
  }
}

/// Insignia compacta con icono y etiqueta usada dentro de [_CategoryCard].
class _MiniBadge extends StatelessWidget {
  const _MiniBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5, color: color),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
