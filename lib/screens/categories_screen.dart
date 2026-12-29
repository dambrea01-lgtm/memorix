/// Pantalla de inicio con el catálogo de temáticas y creación de nuevas áreas.
library;

import 'package:flutter/material.dart';

import '../core/constants/app_icons.dart';
import '../core/theme/app_theme.dart';
import '../models/study_category.dart';
import '../models/study_topic.dart';
import '../state/memorix_store.dart';
import '../widgets/memi_mascot.dart';
import '../widgets/memorix_logo.dart';
import 'category_detail_screen.dart';

/// Pantalla principal del catálogo de **Temáticas** y temarios de estudio.
///
/// Muestra el resumen global del progreso, un buscador en vivo por temática o
/// tema, una cuadrícula animada de temáticas y un diálogo para crear nuevas
/// temáticas personalizadas con icono y color propios.
class CategoriesScreen extends StatefulWidget {
  /// Crea la pantalla de temáticas con accesos directos al Editor y a Juegos.
  const CategoriesScreen({
    super.key,
    required this.store,
    required this.onOpenEditor,
    required this.onOpenGames,
  });

  /// Almacén global de temáticas y progreso del usuario.
  final MemorixStore store;

  /// Callback para abrir el Editor con un temario existente o uno nuevo.
  final void Function(StudyTopic? topic) onOpenEditor;

  /// Callback para saltar a la pestaña de Juegos.
  final VoidCallback onOpenGames;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

/// Estado interno de [CategoriesScreen] encargado del filtro y creación de temáticas.
class _CategoriesScreenState extends State<CategoriesScreen> {
  /// Texto actual escrito en la barra de búsqueda.
  String _searchQuery = '';

  /// Muestra un diálogo modal para crear una temática personalizada con icono y color.
  Future<void> _showCreateCategoryDialog() async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var selectedIcon = 'school';
    var selectedColor = AppIcons.colorPaletteHex.first;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Nueva temática'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la temática',
                    hintText: 'Ej: SQL & Postgres, Redes, Historia...',
                  ),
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
                const Text(
                  'Icono',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppIcons.iconMap.entries.map((entry) {
                    final isSelected = selectedIcon == entry.key;
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setDialogState(() => selectedIcon = entry.key),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppIcons.colorFromHex(selectedColor).withValues(alpha: 0.16)
                              : AppTheme.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? AppIcons.colorFromHex(selectedColor)
                                : AppTheme.border,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Icon(
                          entry.value,
                          size: 20,
                          color: isSelected
                              ? AppIcons.colorFromHex(selectedColor)
                              : AppTheme.textMuted,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Color',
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
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: AppTheme.textPrimary, width: 3)
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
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
              child: const Text('Crear temática'),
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
            content: Text('Temática "${titleCtrl.text.trim()}" creada.'),
          ),
        );
      }
    }
    titleCtrl.dispose();
    descCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    // Filtramos por título/descripción de la temática o por cualquiera de sus temas.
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
                            ? '¡Hola, ${store.profile.username}! Toca una temática para estudiar, gestionar tus tarjetas o entrar a clase.'
                            : 'Aún no tienes tarjetas creadas. Crea tu primera temática o añade un temario para empezar.',
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        onChanged: (v) => setState(() => _searchQuery = v),
                        decoration: InputDecoration(
                          hintText: 'Buscar temática o tema (ej: Flutter, systemd, modal...)',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () => setState(() => _searchQuery = ''),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Tus temáticas de estudio',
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
                  'No se encontraron temáticas que coincidan con tu búsqueda.',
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
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            mainAxisExtent: 228,
                          ),
                          itemBuilder: (context, index) {
                            final category = filtered[index];
                            return TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.0, end: 1.0),
                              duration: Duration(milliseconds: 260 + index * 70),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, child) {
                                return Opacity(
                                  opacity: value,
                                  child: Transform.translate(
                                    offset: Offset(0, (1 - value) * 18),
                                    child: child,
                                  ),
                                );
                              },
                              child: _CategoryCard(
                                category: category,
                                completedTopicIds: store.profile.completedTopicIds,
                                onTap: () {
                                  store.selectCategory(category.id);
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => CategoryDetailScreen(
                                        store: store,
                                        categoryId: category.id,
                                        onEditTopic: (topic) {
                                          Navigator.of(context).pop();
                                          widget.onOpenEditor(topic);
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
          // Wrap evita desbordamientos horizontales en pantallas estrechas.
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
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt_rounded, color: Color(0xFFFDE047), size: 16),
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
            '${store.categories.length} temáticas · ${store.totalTopicsCount} temarios · ${store.totalCardsCount} tarjetas locales listas para repasar y jugar.',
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
                  'Nueva temática',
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

/// Tarjeta visual de una temática con contador de temas, tarjetas y barra de dominio.
class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.completedTopicIds,
    required this.onTap,
  });

  final StudyCategory category;
  final List<String> completedTopicIds;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AppIcons.colorFromHex(category.colorHex);
    final completedCount = category.topics
        .where((t) => completedTopicIds.contains(t.id))
        .length;
    final progress = category.topics.isEmpty
        ? 0.0
        : completedCount / category.topics.length;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      AppIcons.fromKey(category.icon),
                      color: accent,
                      size: 24,
                    ),
                  ),
                  const Spacer(),
                  if (category.isCustom)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: const Text(
                        'Personal',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textMuted,
                        ),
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
              const SizedBox(height: 14),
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
                    fontSize: 13,
                    color: AppTheme.textMuted,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _MiniBadge(
                    icon: Icons.topic_outlined,
                    label: '${category.topics.length} temas',
                    color: accent,
                  ),
                  const SizedBox(width: 8),
                  _MiniBadge(
                    icon: Icons.style_outlined,
                    label: '${category.totalCards} tarjetas',
                    color: AppTheme.textMuted,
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
                  color: accent,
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
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
