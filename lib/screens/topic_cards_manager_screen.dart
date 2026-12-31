/// Gestor visual de tarjetas de un temario y **Baúl de revisión** en cuarentena
/// (revisar, editar, sacar del baúl, añadir y eliminar tarjetas sueltas).
library;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/flashcard.dart';
import '../models/study_topic.dart';
import '../state/memorix_store.dart';
import '../widgets/confirm_dialogs.dart';
import '../widgets/memi_mascot.dart';

/// Pantalla dedicada a **revisar y administrar las tarjetas** de un temario,
/// incluyendo una pestaña específica para el **Baúl de revisión** (tarjetas
/// enviadas a cuarentena desde el modo de estudio para editarlas o borrarlas).
class TopicCardsManagerScreen extends StatefulWidget {
  /// Abre el gestor de tarjetas para el temario identificado por [topicId].
  ///
  /// Si [initialVaultOnly] es `true`, abre directamente en la vista del **Baúl**.
  const TopicCardsManagerScreen({
    super.key,
    required this.store,
    required this.topicId,
    this.initialVaultOnly = false,
  });

  /// Almacén global donde se persisten los cambios en las tarjetas.
  final MemorixStore store;

  /// Identificador del temario cuyas tarjetas se van a gestionar.
  final String topicId;

  /// Si es `true`, muestra inicialmente solo las tarjetas en el Baúl de revisión.
  final bool initialVaultOnly;

  @override
  State<TopicCardsManagerScreen> createState() =>
      _TopicCardsManagerScreenState();
}

/// Estado interno de [TopicCardsManagerScreen] para búsqueda, filtro de Baúl y CRUD.
class _TopicCardsManagerScreenState extends State<TopicCardsManagerScreen> {
  String _search = '';
  late bool _vaultOnly;

  @override
  void initState() {
    super.initState();
    _vaultOnly = widget.initialVaultOnly;
  }

  /// Muestra un diálogo para crear o editar una tarjeta individual del temario.
  ///
  /// Si la tarjeta estaba en el Baúl, ofrece sacarla de cuarentena al guardar.
  Future<void> _showCardEditorDialog(
    StudyTopic topic, {
    Flashcard? existing,
  }) async {
    final conceptCtrl = TextEditingController(text: existing?.concept ?? '');
    final defCtrl = TextEditingController(text: existing?.definition ?? '');
    var releaseFromVault = existing?.isInVault ?? false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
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
                if (existing?.isInVault == true) ...[
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: releaseFromVault,
                    onChanged: (v) =>
                        setDlgState(() => releaseFromVault = v ?? true),
                    title: const Text(
                      'Sacar del Baúl al guardar',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'La tarjeta volverá a estar lista para estudiar normalmente.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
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
            clearTag: releaseFromVault,
          );
        }
      }
      await widget.store.updateTopicCards(topic.id, updated);
    }

    conceptCtrl.dispose();
    defCtrl.dispose();
  }

  /// Saca una tarjeta del Baúl de revisión sin modificar su texto.
  Future<void> _releaseCardFromVault(StudyTopic topic, Flashcard card) async {
    await widget.store.setFlashcardTag(
      topicId: topic.id,
      cardId: card.id,
      tag: null,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tarjeta "${card.concept}" sacada del Baúl.'),
        ),
      );
    }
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

  /// Elimina TODAS las tarjetas del temario tras doble confirmación, conservando
  /// el temario vacío para poder añadir nuevas tarjetas cuando se desee.
  Future<void> _deleteAllCards(StudyTopic topic) async {
    if (topic.cards.isEmpty) return;
    final confirmed = await showDoubleConfirmDeleteDialog(
      context,
      itemLabel: 'todas las tarjetas de "${topic.displayTitle}"',
      warningDetail:
          'Se eliminarán las ${topic.cards.length} tarjetas de este temario. El temario seguirá existiendo vacío para que puedas añadir nuevas tarjetas.',
    );
    if (confirmed && mounted) {
      await widget.store.updateTopicCards(topic.id, const []);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Se han eliminado todas las tarjetas del temario.'),
          ),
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

        final vaultCards = topic.cards.where((c) => c.isInVault).toList();
        final baseList = _vaultOnly ? vaultCards : topic.cards;
        final q = _search.trim().toLowerCase();
        final visibleCards = baseList.where((c) {
          if (q.isEmpty) return true;
          return c.concept.toLowerCase().contains(q) ||
              c.definition.toLowerCase().contains(q);
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(
              _vaultOnly
                  ? 'Baúl · ${topic.displayTitle}'
                  : topic.displayTitle,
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
                  // Cabecera resumen del mazo con botón directo "Borrar todas".
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF0369A1), Color(0xFF0284C7)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.style_rounded,
                                color: Color(0xFFFDE047),
                                size: 21,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    topic.displayTitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    topic.cards.isEmpty
                                        ? 'Sin tarjetas · añade la primera'
                                        : '${topic.cards.length} tarjetas · ${vaultCards.length} en Baúl',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFFFDE047),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (topic.cards.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: () => _showCardEditorDialog(topic),
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: const Color(0xFF0369A1),
                                ),
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text(
                                  'Añadir tarjeta',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _deleteAllCards(topic),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFFECACA),
                                  side: BorderSide(
                                    color: const Color(0xFFFCA5A5)
                                        .withValues(alpha: 0.7),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.delete_sweep_outlined,
                                  size: 18,
                                ),
                                label: const Text('Borrar todas'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Selector rápido en una fila entre Todas las tarjetas y el Baúl de revisión.
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setState(() => _vaultOnly = false),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: !_vaultOnly
                                    ? AppTheme.primary.withValues(alpha: 0.14)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.style_rounded,
                                      size: 16,
                                      color: !_vaultOnly
                                          ? AppTheme.primary
                                          : AppTheme.textMuted,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Todas (${topic.cards.length})',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                        color: !_vaultOnly
                                            ? AppTheme.primary
                                            : AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setState(() => _vaultOnly = true),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: _vaultOnly
                                    ? const Color(0xFFD97706)
                                        .withValues(alpha: 0.16)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.inventory_2_rounded,
                                      size: 16,
                                      color: _vaultOnly
                                          ? const Color(0xFFB45309)
                                          : AppTheme.textMuted,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Baúl (${vaultCards.length})',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                        color: _vaultOnly
                                            ? const Color(0xFFB45309)
                                            : AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  MemiCompanionBar(
                    mood: _vaultOnly
                        ? (vaultCards.isEmpty
                            ? MemiMood.proud
                            : MemiMood.creating)
                        : (topic.cards.isEmpty
                            ? MemiMood.emptyAlert
                            : MemiMood.studying),
                    message: _vaultOnly
                        ? (vaultCards.isEmpty
                            ? '¡Tu Baúl está limpio! Cuando marques una tarjeta con "Baúl" al estudiar, aparecerá aquí en cuarentena.'
                            : 'Aquí están tus ${vaultCards.length} tarjetas en cuarentena. Edítalas para corregirlas, sácalas del baúl o elimínalas.')
                        : (topic.cards.isEmpty
                            ? 'Este temario se ha quedado sin tarjetas. Añade al menos una para poder estudiar o jugar.'
                            : 'Tienes ${topic.cards.length} tarjetas en este temario. Puedes revisarlas, editarlas o eliminar las que ya no necesites.'),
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
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          children: [
                            Icon(
                              _vaultOnly
                                  ? Icons.inventory_2_outlined
                                  : Icons.style_outlined,
                              size: 42,
                              color: AppTheme.textMuted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _vaultOnly
                                  ? 'No hay tarjetas en el Baúl de revisión.'
                                  : 'No hay tarjetas que mostrar.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (_vaultOnly && topic.cards.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              OutlinedButton(
                                onPressed: () =>
                                    setState(() => _vaultOnly = false),
                                child: const Text('Ver todas las tarjetas'),
                              ),
                            ],
                          ],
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
                          color: card.isInVault
                              ? const Color(0xFFFFFBEB)
                              : AppTheme.surface,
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
                                      visualDensity: VisualDensity.compact,
                                      constraints: const BoxConstraints(
                                        minWidth: 34,
                                        minHeight: 34,
                                      ),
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
                                      visualDensity: VisualDensity.compact,
                                      constraints: const BoxConstraints(
                                        minWidth: 34,
                                        minHeight: 34,
                                      ),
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
                                if (card.isInVault) ...[
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      FilledButton.tonalIcon(
                                        onPressed: () => _showCardEditorDialog(
                                          topic,
                                          existing: card,
                                        ),
                                        icon: const Icon(
                                          Icons.edit_rounded,
                                          size: 16,
                                        ),
                                        label: const Text('Corregir y sacar'),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            _releaseCardFromVault(topic, card),
                                        icon: const Icon(
                                          Icons.outbox_rounded,
                                          size: 16,
                                        ),
                                        label: const Text('Sacar del baúl'),
                                      ),
                                    ],
                                  ),
                                ],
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
