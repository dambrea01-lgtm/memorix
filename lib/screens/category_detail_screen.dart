/// Pantalla de detalle que lista los temarios JSON y la clase de Escuela de una temática.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_icons.dart';
import '../core/theme/app_theme.dart';
import '../models/study_topic.dart';
import '../state/memorix_store.dart';
import '../widgets/confirm_dialogs.dart';
import '../widgets/memi_mascot.dart';
import 'flashcards_screen.dart';
import 'games/match_connect_game_screen.dart';
import 'games/memory_flip_game_screen.dart';
import 'games/quiz_speed_game_screen.dart';
import 'games/true_false_game_screen.dart';
import 'professor_classroom_screen.dart';
import 'topic_cards_manager_screen.dart';

/// Pantalla de detalle de una **Temática** concreta.
///
/// Presenta el acceso rápido a la clase del profesor en la Escuela (si existe),
/// el listado completo de temarios JSON pertenecientes a la temática y acciones
/// directas para estudiar flashcards, elegir entre los 4 minijuegos o ver/editar JSON.
class CategoryDetailScreen extends StatelessWidget {
  /// Crea el detalle de la temática identificada por [categoryId].
  const CategoryDetailScreen({
    super.key,
    required this.store,
    required this.categoryId,
    required this.onEditTopic,
  });

  /// Estado global de la aplicación.
  final MemorixStore store;

  /// Identificador de la temática seleccionada.
  final String categoryId;

  /// Callback invocado al pulsar "Editar" sobre un temario.
  final void Function(StudyTopic? topic) onEditTopic;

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

  /// Abre una hoja inferior con los 4 minijuegos educativos disponibles para [topic].
  void _showGamePicker(BuildContext context, StudyTopic topic) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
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
                topic.title,
                style: const TextStyle(color: AppTheme.textMuted),
              ),
              const SizedBox(height: 16),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppTheme.border),
                ),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.hub_rounded, color: AppTheme.primary),
                ),
                title: const Text(
                  'Conectar Conceptos',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Relaciona cada término con su definición por rondas.',
                ),
                trailing: const Icon(Icons.play_arrow_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  store.selectTopic(topic.categoryId, topic.id);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MatchConnectGameScreen(
                        store: store,
                        topic: topic,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppTheme.border),
                ),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.accentMint.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.grid_view_rounded,
                    color: AppTheme.accentMint,
                  ),
                ),
                title: const Text(
                  'Cartas Boca Abajo (Memoria)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Voltea las cartas y conecta parejas de concepto y definición.',
                ),
                trailing: const Icon(Icons.play_arrow_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  store.selectTopic(topic.categoryId, topic.id);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MemoryFlipGameScreen(
                        store: store,
                        topic: topic,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppTheme.border),
                ),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.timer_rounded,
                    color: Color(0xFFF59E0B),
                  ),
                ),
                title: const Text(
                  'Quiz Contrarreloj',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Test de 4 opciones con reloj de 20 segundos y rachas.',
                ),
                trailing: const Icon(Icons.play_arrow_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  store.selectTopic(topic.categoryId, topic.id);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => QuizSpeedGameScreen(
                        store: store,
                        topic: topic,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppTheme.border),
                ),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE11D48).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.rule_rounded,
                    color: Color(0xFFE11D48),
                  ),
                ),
                title: const Text(
                  'Verdadero o Falso Express',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Ráfaga con 3 vidas: decide si la definición es correcta.',
                ),
                trailing: const Icon(Icons.play_arrow_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  store.selectTopic(topic.categoryId, topic.id);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TrueFalseGameScreen(
                        store: store,
                        topic: topic,
                      ),
                    ),
                  );
                },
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
            appBar: AppBar(title: const Text('Temática')),
            body: const Center(child: Text('Temática no encontrada.')),
          );
        }

        final accent = AppIcons.colorFromHex(category.colorHex);
        final categoryLessons = store.lessonsForCategory(category.id);

        return Scaffold(
          appBar: AppBar(
            title: Text(category.title),
            actions: [
              IconButton(
                tooltip: 'Añadir tema',
                onPressed: () {
                  store.selectCategory(category.id);
                  onEditTopic(null);
                },
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
              IconButton(
                tooltip: 'Eliminar temática completa',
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
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            AppIcons.fromKey(category.icon),
                            color: accent,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                category.title,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                category.description,
                                style: const TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${category.topics.length} temarios · ${category.totalCards} tarjetas de estudio',
                                style: TextStyle(
                                  color: accent,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  MemiCompanionBar(
                    mood: MemiMood.studying,
                    message:
                        'Desde aquí puedes estudiar flashcards, lanzar los 4 minijuegos, gestionar tarjetas sueltas o abrir la clase del Prof. Memo.',
                  ),
                  const SizedBox(height: 14),
                  if (categoryLessons.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1E1B4B), Color(0xFF312E81)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.school_rounded,
                                  color: Color(0xFFFDE047),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Escuela · Clase del Prof. Memo',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      categoryLessons.first.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.8),
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ProfessorClassroomScreen(
                                      store: store,
                                      lesson: categoryLessons.first,
                                    ),
                                  ),
                                );
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppTheme.primaryDark,
                              ),
                              icon: const Icon(Icons.play_arrow_rounded, size: 18),
                              label: const Text('Ir a clase'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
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
                              'Esta temática aún no tiene temarios JSON.',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Usa el Editor JSON para importar un archivo o crear tarjetas desde cero.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () {
                                store.selectCategory(category.id);
                                onEditTopic(null);
                              },
                              icon: const Icon(Icons.data_object_rounded),
                              label: const Text('Ir al Editor JSON'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...category.topics.map((topic) {
                      final isCompleted =
                          store.profile.completedTopicIds.contains(topic.id);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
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
                                          Row(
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
                                              const SizedBox(width: 8),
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
                                                        BorderRadius.circular(8),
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
                                              if (isCompleted) ...[
                                                const SizedBox(width: 8),
                                                const Icon(
                                                  Icons.verified_rounded,
                                                  color: AppTheme.accentMint,
                                                  size: 18,
                                                ),
                                              ],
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
                                          onEditTopic(topic);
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
                                          child: Text('Revisar / editar tarjetas'),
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
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 10,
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
                                    if (store.lessonForTopic(topic.id) != null)
                                      FilledButton.tonalIcon(
                                        onPressed: () {
                                          final linkedLesson =
                                              store.lessonForTopic(topic.id)!;
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  ProfessorClassroomScreen(
                                                store: store,
                                                lesson: linkedLesson,
                                              ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.school_rounded,
                                          size: 18,
                                        ),
                                        label: const Text('Clase Prof. Memo'),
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
