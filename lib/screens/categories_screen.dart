/// Pantalla de inicio con el catálogo de asignaturas, sprites creativos y progreso.
library;

import 'package:flutter/material.dart';

import '../core/constants/app_icons.dart';
import '../core/theme/app_theme.dart';
import '../models/study_category.dart';
import '../models/study_topic.dart';
import '../models/user_profile.dart';
import '../state/memorix_store.dart';
import '../widgets/memi_mascot.dart';
import '../widgets/memorix_logo.dart';
import '../widgets/subject_sprite_icon.dart';
import 'category_detail_screen.dart';

/// Pantalla principal del catálogo de **Asignaturas** y temarios de estudio.
///
/// Muestra el resumen global del progreso, un buscador en vivo por asignatura o
/// tema, una cuadrícula animada con los sprites creativos de cada asignatura y
/// un diálogo para crear nuevas asignaturas eligiendo entre 30 sprites de colores.
class CategoriesScreen extends StatefulWidget {
  /// Crea la pantalla de asignaturas con accesos directos al Editor y a Juegos.
  const CategoriesScreen({
    super.key,
    required this.store,
    required this.onOpenEditor,
    required this.onOpenGames,
  });

  /// Almacén global de asignaturas y progreso del usuario.
  final MemorixStore store;

  /// Callback para abrir el Editor con un temario existente o uno nuevo.
  final void Function(StudyTopic? topic, {String? categoryId}) onOpenEditor;

  /// Callback para saltar a la pestaña de Juegos.
  final VoidCallback onOpenGames;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

/// Estado interno de [CategoriesScreen] encargado del filtro y creación de asignaturas.
class _CategoriesScreenState extends State<CategoriesScreen> {
  /// Texto actual escrito en la barra de búsqueda.
  String _searchQuery = '';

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
    // ListenableBuilder asegura reactividad instantánea incluso dentro del Navigator anidado.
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
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1080),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _HeroHeader(
                            store: store,
                            onCreateCategory: _showCreateCategoryDialog,
                            onOpenEditor: () => widget.onOpenEditor(null),
                          ),
                          const SizedBox(height: 14),
                          MemiCompanionBar(
                            mood: store.hasPlayableTopics
                                ? MemiMood.studying
                                : MemiMood.emptyAlert,
                            message: store.hasPlayableTopics
                                ? '¡Hola, ${store.profile.username}! Toca cualquier asignatura para ver tus progresos en tarjetas, juegos y clases del Prof. Memo.'
                                : 'Aún no tienes tarjetas creadas. Crea tu primera asignatura o añade un temario para empezar.',
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            onChanged: (v) => setState(() => _searchQuery = v),
                            decoration: InputDecoration(
                              hintText:
                                  'Buscar asignatura o tema (ej: Astronomía, Cocina...)',
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.close_rounded),
                                      onPressed: () =>
                                          setState(() => _searchQuery = ''),
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Tus asignaturas de estudio',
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
                                '${filtered.length} disponibles',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (filtered.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(
                      'No se encontraron asignaturas que coincidan con tu búsqueda.',
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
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
                            return GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filtered.length,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                mainAxisExtent: 244,
                              ),
                              itemBuilder: (context, index) {
                                final category = filtered[index];
                                final catLessons =
                                    store.lessonsForCategory(category.id);
                                return TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0.0, end: 1.0),
                                  duration:
                                      Duration(milliseconds: 260 + index * 60),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, value, child) {
                                    return Opacity(
                                      opacity: value,
                                      child: Transform.translate(
                                        offset: Offset(0, (1 - value) * 16),
                                        child: child,
                                      ),
                                    );
                                  },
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
                                    onTap: () {
                                      store.selectCategory(category.id);
                                      // Navegamos en el Navigator anidado de Tarjetas para
                                      // mantener la barra de navegación inferior siempre visible.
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
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                );
                              },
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

/// Cabecera destacada con versión de la app, nivel del usuario y accesos rápidos.
class _HeroHeader extends StatelessWidget {
  const _HeroHeader({
    required this.store,
    required this.onCreateCategory,
    required this.onOpenEditor,
  });

  final MemorixStore store;
  final VoidCallback onCreateCategory;
  final VoidCallback onOpenEditor;

  @override
  Widget build(BuildContext context) {
    final profile = store.profile;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6C63FF), Color(0xFF4F46E5)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.24),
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
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const MemorixLogo(size: 26, showShadow: false),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'MEMORIX · v0.2.0',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.bolt_rounded,
                      color: Color(0xFFFDE047),
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Nivel ${profile.level} · ${profile.totalPoints} pts',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Aprende y memoriza a tu ritmo',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${store.categories.length} asignaturas · ${store.totalTopicsCount} temarios · ${store.totalCardsCount} tarjetas locales listas para repasar y jugar.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: onCreateCategory,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.primaryDark,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.create_new_folder_outlined, size: 18),
                label: const Text(
                  'Nueva asignatura',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onOpenEditor,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.edit_note_rounded, size: 18),
                label: const Text(
                  'Crear tarjetas',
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

/// Tarjeta visual de una asignatura con su sprite creativo e indicadores de avance.
class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.profile,
    required this.lessonsCount,
    required this.completedLessonsCount,
    required this.onTap,
  });

  final StudyCategory category;
  final UserProfile profile;
  final int lessonsCount;
  final int completedLessonsCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AppIcons.colorFromHex(category.colorHex);
    final reviewedTopicsCount = category.topics
        .where((t) => profile.isFlashcardsCompleted(t.id))
        .length;
    final playedGamesTopicsCount = category.topics
        .where((t) => profile.gamesCompletedCountForTopic(t.id) > 0)
        .length;
    final totalUnits = category.topics.length + lessonsCount;
    final doneUnits =
        reviewedTopicsCount + completedLessonsCount;
    final progress = totalUnits == 0 ? 0.0 : (doneUnits / totalUnits).clamp(0.0, 1.0);
    final allReviewed =
        category.topics.isNotEmpty && reviewedTopicsCount == category.topics.length;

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
                    size: 48,
                  ),
                  const Spacer(),
                  if (allReviewed)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.accentMint.withValues(alpha: 0.14),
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
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: AppTheme.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                category.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Text(
                  category.description,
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
                    label: '$playedGamesTopicsCount/${category.topics.length} juegos',
                    color: playedGamesTopicsCount > 0
                        ? AppTheme.accentMint
                        : AppTheme.textMuted,
                  ),
                  if (lessonsCount > 0)
                    _MiniBadge(
                      icon: Icons.school_outlined,
                      label: '$completedLessonsCount/$lessonsCount clases',
                      color: completedLessonsCount > 0
                          ? const Color(0xFF7C3AED)
                          : AppTheme.textMuted,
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
                  color: allReviewed ? AppTheme.accentMint : accent,
                ),
              ),
            ],
          ),
        ),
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
