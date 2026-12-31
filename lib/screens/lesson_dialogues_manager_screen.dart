/// Gestor visual profesional de los diálogos de una clase del **Profesor Memo**.
///
/// Permite ver cada diálogo numerado (`#1`, `#2`, `#3`...), editar su animación
/// (entre las 50 disponibles en Flame), texto de pizarra y mensaje, reordenar
/// pasos, añadir diálogos nuevos, eliminar diálogos sueltos o borrar la clase
/// completa con doble confirmación, manteniendo siempre visible el menú inferior.
library;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/school_lesson.dart';
import '../state/memorix_store.dart';
import '../widgets/confirm_dialogs.dart';
import '../widgets/memi_mascot.dart';
import 'professor_classroom_screen.dart';

/// Pantalla dedicada a **gestionar y editar los diálogos del Profesor Memo**
/// vinculados a un tema concreto ([topicId]) o a una clase concreta ([lessonId]).
///
/// Si el tema todavía no tiene una clase creada, el primer diálogo añadido crea
/// automáticamente la lección vinculada a ese tema y la guarda en [store].
class LessonDialoguesManagerScreen extends StatefulWidget {
  /// Abre el gestor de diálogos para la clase de [topicId] (o [lessonId]).
  const LessonDialoguesManagerScreen({
    super.key,
    required this.store,
    required this.categoryId,
    this.topicId,
    this.lessonId,
  });

  /// Almacén global donde se persisten los cambios de la clase.
  final MemorixStore store;

  /// Identificador de la asignatura a la que pertenece la clase.
  final String categoryId;

  /// Identificador del tema vinculado (cuando la clase pertenece a un tema).
  final String? topicId;

  /// Identificador opcional de una clase ya existente (útil para clases generales).
  final String? lessonId;

  @override
  State<LessonDialoguesManagerScreen> createState() =>
      _LessonDialoguesManagerScreenState();
}

/// Estado interno de [LessonDialoguesManagerScreen] para búsqueda, CRUD y modales.
class _LessonDialoguesManagerScreenState
    extends State<LessonDialoguesManagerScreen> {
  String _search = '';

  /// Resuelve la lección actual asociada a [widget.lessonId] o [widget.topicId].
  SchoolLesson? _resolveLesson() {
    if (widget.lessonId != null) {
      for (final l in widget.store.schoolLessons) {
        if (l.id == widget.lessonId) return l;
      }
    }
    if (widget.topicId != null) {
      return widget.store.lessonForTopic(widget.topicId!);
    }
    return null;
  }

  /// Devuelve el título sugerido para la clase cuando aún no se ha creado.
  String _defaultLessonTitle() {
    final topic =
        widget.topicId != null ? widget.store.topicById(widget.topicId!) : null;
    if (topic != null) return 'Clase · ${topic.title}';
    final cat = widget.store.categoryById(widget.categoryId);
    return 'Clase · ${cat?.title ?? 'Nueva clase'}';
  }

  /// Persiste la lista actualizada de [dialogues], creando la clase si no existía.
  Future<SchoolLesson> _saveDialoguesList(
    List<ProfessorDialogue> dialogues, {
    String? titleOverride,
    String? descriptionOverride,
  }) async {
    final existing = _resolveLesson();
    final topic =
        widget.topicId != null ? widget.store.topicById(widget.topicId!) : null;

    final updated = existing != null
        ? existing.copyWith(
            title: titleOverride ?? existing.title,
            description: descriptionOverride ?? existing.description,
            dialogues: dialogues,
            isCustom: true,
          )
        : SchoolLesson(
            id: widget.lessonId ??
                'school_${widget.topicId ?? widget.categoryId}_${DateTime.now().millisecondsSinceEpoch}',
            categoryId: widget.categoryId,
            topicId: widget.topicId,
            title: titleOverride ?? _defaultLessonTitle(),
            description: descriptionOverride ??
                (topic != null
                    ? 'Explicación paso a paso del Profesor Memo sobre ${topic.title}.'
                    : 'Explicación paso a paso del Profesor Memo.'),
            professorName: 'Profesor Memo',
            dialogues: dialogues,
            isCustom: true,
          );

    await widget.store.saveCustomSchoolLesson(updated);
    return updated;
  }

  /// Abre un selector modal con buscador para elegir cualquiera de las 50 animaciones.
  Future<ProfessorAnimation?> _pickAnimation(
    ProfessorAnimation current,
  ) async {
    var query = '';
    return showDialog<ProfessorAnimation>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final q = query.trim().toLowerCase();
          final matches = ProfessorAnimation.values.where((a) {
            if (q.isEmpty) return true;
            return a.label.toLowerCase().contains(q) ||
                a.key.toLowerCase().contains(q) ||
                a.shortHint.toLowerCase().contains(q);
          }).toList();

          return AlertDialog(
            title: const Text('Elige animación del Profesor Memo (50)'),
            content: SizedBox(
              width: 500,
              height: 410,
              child: Column(
                children: [
                  TextField(
                    onChanged: (v) => setDlgState(() => query = v),
                    decoration: const InputDecoration(
                      hintText: 'Buscar (ej: Memi, chef, surf, ninja...)',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.separated(
                      itemCount: matches.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, idx) {
                        final anim = matches[idx];
                        final selected = anim == current;
                        return ListTile(
                          selected: selected,
                          leading: CircleAvatar(
                            backgroundColor: anim.color.withValues(alpha: 0.16),
                            child: Icon(anim.icon, color: anim.color, size: 20),
                          ),
                          title: Text(
                            anim.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: Text(
                            anim.shortHint,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: selected
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color: anim.color,
                                )
                              : null,
                          onTap: () => Navigator.pop(ctx, anim),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Abre un diálogo profesional para **añadir** un nuevo diálogo o **editar** uno existente.
  Future<void> _showDialogueEditorDialog({
    ProfessorDialogue? existing,
    int? dialogueNumber,
  }) async {
    final boardCtrl = TextEditingController(text: existing?.boardTitle ?? '');
    final textCtrl = TextEditingController(text: existing?.text ?? '');
    var selectedAnim = existing?.animation ?? ProfessorAnimation.explaining;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(
            existing == null
                ? 'Añadir diálogo #${dialogueNumber ?? 1}'
                : 'Editar diálogo #${dialogueNumber ?? ''}',
          ),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Animación del Profesor Memo',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      final picked = await _pickAnimation(selectedAnim);
                      if (picked != null) {
                        setDlgState(() => selectedAnim = picked);
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: selectedAnim.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selectedAnim.color.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor:
                                selectedAnim.color.withValues(alpha: 0.18),
                            child: Icon(
                              selectedAnim.icon,
                              size: 18,
                              color: selectedAnim.color,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  selectedAnim.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: selectedAnim.color,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Text(
                                  selectedAnim.shortHint,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.swap_horiz_rounded,
                            color: selectedAnim.color,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: boardCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Título en la pizarra (opcional)',
                      hintText: 'Ej: CONCEPTO CLAVE',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: textCtrl,
                    autofocus: existing == null,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Mensaje del Profesor Memo *',
                      hintText: 'Escribe lo que explicará el profesor en este paso...',
                    ),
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
            FilledButton.icon(
              onPressed: () {
                if (textCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx, true);
              },
              icon: const Icon(Icons.check_rounded, size: 18),
              label: Text(
                existing == null ? 'Añadir diálogo' : 'Guardar cambios',
              ),
            ),
          ],
        ),
      ),
    );

    if (saved == true && textCtrl.text.trim().isNotEmpty) {
      final currentList = List<ProfessorDialogue>.from(
        _resolveLesson()?.dialogues ?? const <ProfessorDialogue>[],
      );
      if (existing == null) {
        currentList.add(
          ProfessorDialogue(
            id: 'dlg_${DateTime.now().millisecondsSinceEpoch}',
            animation: selectedAnim,
            boardTitle: boardCtrl.text.trim(),
            text: textCtrl.text.trim(),
          ),
        );
      } else {
        final idx = currentList.indexWhere((d) => d.id == existing.id);
        if (idx >= 0) {
          currentList[idx] = existing.copyWith(
            animation: selectedAnim,
            boardTitle: boardCtrl.text.trim(),
            text: textCtrl.text.trim(),
          );
        }
      }
      await _saveDialoguesList(currentList);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              existing == null
                  ? 'Diálogo añadido correctamente.'
                  : 'Diálogo actualizado.',
            ),
          ),
        );
      }
    }

    boardCtrl.dispose();
    textCtrl.dispose();
  }

  /// Permite editar el título y descripción general de la clase del Profesor Memo.
  Future<void> _editLessonMetadata(SchoolLesson lesson) async {
    final titleCtrl = TextEditingController(text: lesson.title);
    final descCtrl = TextEditingController(text: lesson.description);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Datos de la clase'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Título de la clase *',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Descripción breve',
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
              if (titleCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await _saveDialoguesList(
        lesson.dialogues,
        titleOverride: titleCtrl.text.trim(),
        descriptionOverride: descCtrl.text.trim(),
      );
    }

    titleCtrl.dispose();
    descCtrl.dispose();
  }

  /// Mueve un diálogo una posición hacia arriba o hacia abajo y guarda el orden.
  Future<void> _moveDialogue(int oldIndex, int newIndex) async {
    final lesson = _resolveLesson();
    if (lesson == null) return;
    final list = List<ProfessorDialogue>.from(lesson.dialogues);
    if (newIndex < 0 || newIndex >= list.length) return;
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    await _saveDialoguesList(list);
  }

  /// Elimina un diálogo concreto tras confirmar; si era el último, elimina la clase vacía.
  Future<void> _deleteSingleDialogue(
    SchoolLesson lesson,
    ProfessorDialogue dialogue,
    int displayIndex,
  ) async {
    final isLast = lesson.dialogues.length <= 1;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Eliminar diálogo #$displayIndex'),
        content: Text(
          isLast
              ? 'Este es el último diálogo de la clase. Si lo borras, la clase quedará vacía hasta que añadas otro diálogo.'
              : '¿Quieres eliminar el diálogo #$displayIndex del Profesor Memo?',
        ),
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
      final remaining =
          lesson.dialogues.where((d) => d.id != dialogue.id).toList();
      if (remaining.isEmpty) {
        await widget.store.deleteCustomSchoolLesson(lesson.id);
      } else {
        await _saveDialoguesList(remaining);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Diálogo #$displayIndex eliminado.')),
        );
      }
    }
  }

  /// Elimina todos los diálogos (la clase completa) tras doble confirmación.
  Future<void> _deleteEntireLesson(SchoolLesson lesson) async {
    final ok = await showDoubleConfirmDeleteDialog(
      context,
      itemLabel: lesson.title,
      warningDetail:
          'Se eliminarán los ${lesson.dialogues.length} diálogos de esta clase del Profesor Memo.',
    );
    if (ok && mounted) {
      await widget.store.deleteCustomSchoolLesson(lesson.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Clase del Profesor Memo eliminada.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final lesson = _resolveLesson();
        final allDialogues = lesson?.dialogues ?? const <ProfessorDialogue>[];
        final topic = widget.topicId != null
            ? widget.store.topicById(widget.topicId!)
            : null;
        final headerTitle =
            lesson?.title ?? (topic?.title ?? _defaultLessonTitle());

        final q = _search.trim().toLowerCase();
        // Mantenemos el índice real (#1, #2...) incluso al filtrar.
        final visibleEntries = <(int, ProfessorDialogue)>[];
        for (var i = 0; i < allDialogues.length; i++) {
          final d = allDialogues[i];
          if (q.isEmpty ||
              d.text.toLowerCase().contains(q) ||
              d.boardTitle.toLowerCase().contains(q) ||
              d.animation.label.toLowerCase().contains(q)) {
            visibleEntries.add((i, d));
          }
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(
              'Diálogos · $headerTitle',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              if (lesson != null && allDialogues.isNotEmpty)
                IconButton(
                  tooltip: 'Probar clase en el aula',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ProfessorClassroomScreen(
                          store: widget.store,
                          lesson: lesson,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.play_circle_outline_rounded,
                    color: AppTheme.primary,
                  ),
                ),
              if (lesson != null)
                IconButton(
                  tooltip: 'Eliminar clase completa',
                  onPressed: () => _deleteEntireLesson(lesson),
                  icon: const Icon(
                    Icons.delete_forever_outlined,
                    color: Colors.redAccent,
                  ),
                ),
              const SizedBox(width: 4),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showDialogueEditorDialog(
              dialogueNumber: allDialogues.length + 1,
            ),
            icon: const Icon(Icons.add_comment_rounded),
            label: const Text('Añadir diálogo'),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  // Cabecera resumen de la clase con contador y edición de título.
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1E1B4B), Color(0xFF4338CA)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.school_rounded,
                                color: Color(0xFFFDE047),
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    headerTitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    allDialogues.isEmpty
                                        ? 'Sin diálogos aún · añade el primero'
                                        : '${allDialogues.length} diálogos del Profesor Memo',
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
                            if (lesson != null)
                              IconButton(
                                tooltip: 'Editar título de la clase',
                                onPressed: () => _editLessonMetadata(lesson),
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                          ],
                        ),
                        if (lesson != null && allDialogues.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => ProfessorClassroomScreen(
                                        store: widget.store,
                                        lesson: lesson,
                                      ),
                                    ),
                                  );
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppTheme.primaryDark,
                                ),
                                icon: const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 19,
                                ),
                                label: const Text(
                                  'Probar en el aula',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _deleteEntireLesson(lesson),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFFECACA),
                                  side: BorderSide(
                                    color: const Color(0xFFFCA5A5)
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.delete_sweep_outlined,
                                  size: 18,
                                ),
                                label: const Text('Borrar todos'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  MemiCompanionBar(
                    mood: allDialogues.isEmpty
                        ? MemiMood.creating
                        : MemiMood.listening,
                    message: allDialogues.isEmpty
                        ? 'Este tema todavía no tiene clase del Profesor Memo. Pulsa "Añadir diálogo" para escribir el paso #1 y elegir su animación.'
                        : 'Cada tarjeta numerada es un diálogo del Profesor Memo. Puedes editar su texto, cambiar su animación entre 50, reordenarlo o eliminarlo.',
                  ),
                  const SizedBox(height: 12),

                  if (allDialogues.isNotEmpty) ...[
                    TextField(
                      onChanged: (v) => setState(() => _search = v),
                      decoration: const InputDecoration(
                        hintText:
                            'Buscar por texto, pizarra o animación...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  if (allDialogues.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 46,
                              color: AppTheme.textMuted,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Aún no hay diálogos en esta clase',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Crea el diálogo #1 del Profesor Memo con la animación que prefieras y ve construyendo la explicación paso a paso.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () =>
                                  _showDialogueEditorDialog(dialogueNumber: 1),
                              icon: const Icon(Icons.add_comment_rounded),
                              label: const Text('Añadir diálogo #1'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (visibleEntries.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'No hay diálogos que coincidan con tu búsqueda.',
                            style: TextStyle(color: AppTheme.textMuted),
                          ),
                        ),
                      ),
                    )
                  else
                    ...visibleEntries.map((entry) {
                      final realIndex = entry.$1;
                      final dlg = entry.$2;
                      final number = realIndex + 1;
                      final anim = dlg.animation;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: anim.color.withValues(alpha: 0.35),
                              width: 1.3,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Cabecera del diálogo: #Número + Animación + Reordenar/Editar/Borrar.
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: anim.color,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '#$number',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              anim.color.withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              anim.icon,
                                              size: 14,
                                              color: anim.color,
                                            ),
                                            const SizedBox(width: 5),
                                            Flexible(
                                              child: Text(
                                                anim.label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: anim.color,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (dlg.boardTitle.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0F172A),
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Text(
                                      'PIZARRA · ${dlg.boardTitle}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFFDE047),
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Text(
                                  dlg.text,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppTheme.textPrimary,
                                    height: 1.45,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                // Barra limpia de acciones del diálogo (reordenar, editar, borrar).
                                Wrap(
                                  spacing: 4,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (q.isEmpty && realIndex > 0)
                                          IconButton(
                                            tooltip: 'Subir diálogo',
                                            visualDensity:
                                                VisualDensity.compact,
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(
                                              minWidth: 32,
                                              minHeight: 32,
                                            ),
                                            onPressed: () => _moveDialogue(
                                              realIndex,
                                              realIndex - 1,
                                            ),
                                            icon: const Icon(
                                              Icons.arrow_upward_rounded,
                                              size: 18,
                                            ),
                                          ),
                                        if (q.isEmpty &&
                                            realIndex < allDialogues.length - 1)
                                          IconButton(
                                            tooltip: 'Bajar diálogo',
                                            visualDensity:
                                                VisualDensity.compact,
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(
                                              minWidth: 32,
                                              minHeight: 32,
                                            ),
                                            onPressed: () => _moveDialogue(
                                              realIndex,
                                              realIndex + 1,
                                            ),
                                            icon: const Icon(
                                              Icons.arrow_downward_rounded,
                                              size: 18,
                                            ),
                                          ),
                                      ],
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        OutlinedButton.icon(
                                          onPressed: () =>
                                              _showDialogueEditorDialog(
                                            existing: dlg,
                                            dialogueNumber: number,
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            visualDensity:
                                                VisualDensity.compact,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 16,
                                          ),
                                          label: const Text('Editar'),
                                        ),
                                        const SizedBox(width: 4),
                                        IconButton(
                                          tooltip: 'Eliminar diálogo',
                                          visualDensity: VisualDensity.compact,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(
                                            minWidth: 32,
                                            minHeight: 32,
                                          ),
                                          onPressed: () =>
                                              _deleteSingleDialogue(
                                            lesson!,
                                            dlg,
                                            number,
                                          ),
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: Colors.redAccent,
                                            size: 19,
                                          ),
                                        ),
                                      ],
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
