/// Gestor visual de tarjetas de un temario (revisar, añadir, editar y eliminar).
library;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/flashcard.dart';
import '../models/study_topic.dart';
import '../state/memorix_store.dart';
import '../widgets/confirm_dialogs.dart';
import '../widgets/memi_mascot.dart';

/// Pantalla dedicada a **revisar y administrar las tarjetas** de un temario.
///
/// Permite buscar entre las tarjetas creadas, editar el concepto y definición
/// de cualquier tarjeta individual, añadir tarjetas nuevas rápidamente, eliminar
/// tarjetas concretas o borrar el temario completo con doble confirmación.
class TopicCardsManagerScreen extends StatefulWidget {
  /// Abre el gestor de tarjetas para el temario identificado por [topicId].
  const TopicCardsManagerScreen({
    super.key,
    required this.store,
    required this.topicId,
  });

  /// Almacén global donde se persisten los cambios en las tarjetas.
  final MemorixStore store;

  /// Identificador del temario cuyas tarjetas se van a gestionar.
  final String topicId;

  @override
  State<TopicCardsManagerScreen> createState() =>
      _TopicCardsManagerScreenState();
}

/// Estado interno de [TopicCardsManagerScreen] para búsqueda y diálogos CRUD.
class _TopicCardsManagerScreenState extends State<TopicCardsManagerScreen> {
  String _search = '';

  /// Muestra un diálogo para crear o editar una tarjeta individual del temario.
  Future<void> _showCardEditorDialog(
    StudyTopic topic, {
    Flashcard? existing,
  }) async {
    final conceptCtrl = TextEditingController(text: existing?.concept ?? '');
    final defCtrl = TextEditingController(text: existing?.definition ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Nueva tarjeta' : 'Editar tarjeta'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: conceptCtrl,
                decoration: const InputDecoration(
                  labelText: 'Concepto *',
                  hintText: 'Término o pregunta clave',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: defCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Definición *',
                  hintText: 'Explicación o ejemplo',
                ),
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
              if (conceptCtrl.text.trim().isEmpty ||
                  defCtrl.text.trim().isEmpty) {
                return;
              }
              Navigator.pop(ctx, true);
            },
            child: Text(existing == null ? 'Añadir' : 'Guardar cambios'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final updated = List<Flashcard>.from(topic.cards);
      if (existing == null) {
        updated.add(
          Flashcard(
            id: 'card_${DateTime.now().millisecondsSinceEpoch}',
            concept: conceptCtrl.text.trim(),
            definition: defCtrl.text.trim(),
          ),
        );
      } else {
        final idx = updated.indexWhere((c) => c.id == existing.id);
        if (idx >= 0) {
          updated[idx] = existing.copyWith(
            concept: conceptCtrl.text.trim(),
            definition: defCtrl.text.trim(),
          );
        }
      }
      await widget.store.updateTopicCards(topic.id, updated);
    }

    conceptCtrl.dispose();
    defCtrl.dispose();
  }

  /// Elimina una tarjeta concreta tras confirmar con el usuario.
  Future<void> _deleteSingleCard(StudyTopic topic, Flashcard card) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar tarjeta'),
        content: Text('¿Quieres eliminar la tarjeta "${card.concept}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (ok == true) {
      final updated = topic.cards.where((c) => c.id != card.id).toList();
      await widget.store.updateTopicCards(topic.id, updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tarjeta "${card.concept}" eliminada.')),
        );
      }
    }
  }

  /// Elimina el temario entero con doble confirmación y regresa a la pantalla previa.
  Future<void> _deleteEntireTopic(StudyTopic topic) async {
    final confirmed = await showDoubleConfirmDeleteDialog(
      context,
      itemLabel: topic.title,
      warningDetail:
          'Se perderán sus ${topic.cards.length} tarjetas de estudio de forma permanente.',
    );
    if (confirmed && mounted) {
      await widget.store.deleteCustomTopic(topic.id);
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final topic = widget.store.topicById(widget.topicId);
        if (topic == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Gestionar tarjetas')),
            body: const Center(child: Text('Temario no encontrado.')),
          );
        }

        final q = _search.trim().toLowerCase();
        final visibleCards = topic.cards.where((c) {
          if (q.isEmpty) return true;
          return c.concept.toLowerCase().contains(q) ||
              c.definition.toLowerCase().contains(q);
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(
              topic.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                tooltip: 'Añadir tarjeta',
                onPressed: () => _showCardEditorDialog(topic),
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
              IconButton(
                tooltip: 'Eliminar temario completo',
                onPressed: () => _deleteEntireTopic(topic),
                icon: const Icon(
                  Icons.delete_forever_outlined,
                  color: Colors.redAccent,
                ),
              ),
              const SizedBox(width: 6),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showCardEditorDialog(topic),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Nueva tarjeta'),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  MemiCompanionBar(
                    mood: topic.cards.isEmpty
                        ? MemiMood.emptyAlert
                        : MemiMood.studying,
                    message: topic.cards.isEmpty
                        ? 'Este temario se ha quedado sin tarjetas. Añade al menos una para poder estudiar o jugar.'
                        : 'Tienes ${topic.cards.length} tarjetas en este temario. Puedes revisarlas, editarlas o eliminar las que ya no necesites.',
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: const InputDecoration(
                      hintText: 'Filtrar tarjetas por concepto o definición...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (visibleCards.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: Center(
                          child: Text(
                            'No hay tarjetas que mostrar.',
                            style: TextStyle(color: AppTheme.textMuted),
                          ),
                        ),
                      ),
                    )
                  else
                    ...List.generate(visibleCards.length, (i) {
                      final card = visibleCards[i];
                      final tag = card.tag;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: tag != null
                                  ? tag.color.withValues(alpha: 0.55)
                                  : AppTheme.border,
                              width: tag != null ? 1.6 : 1,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: (tag?.color ?? AppTheme.primary)
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (tag != null) ...[
                                            Icon(
                                              tag.icon,
                                              size: 13,
                                              color: tag.color,
                                            ),
                                            const SizedBox(width: 4),
                                          ],
                                          Text(
                                            tag != null
                                                ? tag.label
                                                : '#${i + 1}',
                                            style: TextStyle(
                                              color: tag?.color ??
                                                  AppTheme.primary,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 11.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        card.concept,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Editar tarjeta',
                                      onPressed: () => _showCardEditorDialog(
                                        topic,
                                        existing: card,
                                      ),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 19,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Eliminar tarjeta',
                                      onPressed: () =>
                                          _deleteSingleCard(topic, card),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 19,
                                        color: Colors.redAccent,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  card.definition,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: AppTheme.textMuted,
                                    height: 1.4,
                                  ),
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
