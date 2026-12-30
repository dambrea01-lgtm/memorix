/// Estudio completo de creación y edición: Asignaturas, Temas/Tarjetas y Escuela.
///
/// Organizado en 3 áreas claras:
/// 1. **Asignaturas**: crear, editar (nombre, descripción, icono, color) o borrar.
/// 2. **Tarjetas**: crear/editar temas en Modo Fácil (por defecto), borrar
///    tarjetas sueltas, vincular una clase del Profesor Memo o usar el Modo Avanzado.
/// 3. **Clases**: crear/editar clases del Profesor Memo enlazadas a cada tema,
///    añadir/reordenar/borrar diálogos sueltos con selector de 50 animaciones
///    en Flame (5 con Memi en vivo) o usar el Modo Avanzado.
library;

import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_icons.dart';
import '../core/theme/app_theme.dart';
import '../data/memorix_repository.dart';
import '../models/flashcard.dart';
import '../models/school_lesson.dart';
import '../models/study_category.dart';
import '../models/study_topic.dart';
import '../state/memorix_store.dart';
import '../widgets/confirm_dialogs.dart';
import '../widgets/memi_mascot.dart';
import '../widgets/subject_sprite_icon.dart';
import 'professor_classroom_screen.dart';

/// Dominio activo dentro del Estudio de Creación y Edición.
enum EditorDomain {
  /// Gestión de asignaturas (crear, editar apariencia o eliminar).
  subjects,

  /// Creación y edición de temas y tarjetas de estudio (`StudyTopic`).
  cards,

  /// Creación y edición de clases animadas del Profesor Memo (`SchoolLesson`).
  school,
}

/// Fila mutable de controladores de texto para editar una tarjeta visualmente.
class _EditableCardRow {
  _EditableCardRow({String concept = '', String definition = ''})
      : conceptCtrl = TextEditingController(text: concept),
        definitionCtrl = TextEditingController(text: definition);

  final TextEditingController conceptCtrl;
  final TextEditingController definitionCtrl;

  void dispose() {
    conceptCtrl.dispose();
    definitionCtrl.dispose();
  }
}

/// Fila mutable de controladores para editar un diálogo y su animación en Flame.
class _EditableDialogueRow {
  _EditableDialogueRow({
    this.animation = ProfessorAnimation.explaining,
    String boardTitle = '',
    String text = '',
  })  : boardTitleCtrl = TextEditingController(text: boardTitle),
        textCtrl = TextEditingController(text: text);

  ProfessorAnimation animation;
  final TextEditingController boardTitleCtrl;
  final TextEditingController textCtrl;

  void dispose() {
    boardTitleCtrl.dispose();
    textCtrl.dispose();
  }
}

/// Pantalla del **Estudio de Creación y Edición** (Visual por defecto + Modo JSON).
class JsonEditorScreen extends StatefulWidget {
  /// Crea el editor con dominio y entidad inicial opcionales.
  const JsonEditorScreen({
    super.key,
    required this.store,
    this.initialDomain = EditorDomain.cards,
    this.initialTopic,
    this.initialLesson,
    this.initialCategoryId,
    this.initialLinkedTopicId,
    this.onConsumeInitialData,
  });

  /// Almacén global donde se persisten asignaturas, temarios y clases creadas.
  final MemorixStore store;

  /// Dominio mostrado inicialmente (`subjects`, `cards` o `school`).
  final EditorDomain initialDomain;

  /// Temario opcional precargado para editar.
  final StudyTopic? initialTopic;

  /// Lección de escuela opcional precargada para editar.
  final SchoolLesson? initialLesson;

  /// Asignatura preseleccionada al saltar desde un tema o desde Escuela.
  final String? initialCategoryId;

  /// Tema de tarjetas preseleccionado al crear una nueva clase del Profesor Memo.
  final String? initialLinkedTopicId;

  /// Callback notificado tras consumir los parámetros iniciales.
  final VoidCallback? onConsumeInitialData;

  @override
  State<JsonEditorScreen> createState() => _JsonEditorScreenState();
}

/// Estado de [JsonEditorScreen] que coordina Asignaturas, Tarjetas y Escuela.
class _JsonEditorScreenState extends State<JsonEditorScreen>
    with SingleTickerProviderStateMixin {
  /// Pestaña 0 = Creador Visual (por defecto), Pestaña 1 = Modo JSON.
  late final TabController _tabController;

  late EditorDomain _domain;
  String? _selectedCategoryId;

  // --- ESTADO DE TEMAS / TARJETAS ---
  String? _editingTopicId;
  final TextEditingController _visualTitleCtrl = TextEditingController();
  final TextEditingController _visualCourseCtrl = TextEditingController();
  final TextEditingController _visualSectionCtrl = TextEditingController();
  final TextEditingController _visualDescriptionCtrl = TextEditingController();
  final List<_EditableCardRow> _visualCards = [];

  final TextEditingController _rawCardJsonCtrl = TextEditingController();
  final TextEditingController _importCardTitleOverrideCtrl =
      TextEditingController();
  TopicParseResult? _liveCardParseResult;

  // --- ESTADO DE CLASES (PROFESOR MEMO) ---
  String? _editingLessonId;
  String? _linkedTopicId;
  final TextEditingController _schoolTitleCtrl = TextEditingController();
  final TextEditingController _schoolDescCtrl = TextEditingController();
  final TextEditingController _schoolProfNameCtrl =
      TextEditingController(text: 'Profesor Memo');
  final List<_EditableDialogueRow> _visualDialogues = [];

  final TextEditingController _rawSchoolJsonCtrl = TextEditingController();
  final TextEditingController _importSchoolTitleOverrideCtrl =
      TextEditingController();
  SchoolLessonParseResult? _liveSchoolParseResult;

  @override
  void initState() {
    super.initState();
    _domain = widget.initialDomain;
    _tabController = TabController(length: 2, vsync: this, initialIndex: 0);
    _selectedCategoryId = widget.store.selectedCategory?.id ??
        (widget.store.categories.isNotEmpty
            ? widget.store.categories.first.id
            : null);

    _resetVisualCardBuilder();
    _rawCardJsonCtrl.text = MemorixRepository.sampleJsonTemplate();
    _validateRawCardJson();

    _resetVisualSchoolBuilder();
    _rawSchoolJsonCtrl.text = MemorixRepository.sampleSchoolLessonJsonTemplate();
    _validateRawSchoolJson();

    if (widget.initialTopic != null) {
      _domain = EditorDomain.cards;
      _loadTopicIntoEditors(widget.initialTopic!);
      widget.onConsumeInitialData?.call();
    } else if (widget.initialLesson != null) {
      _domain = EditorDomain.school;
      _loadLessonIntoEditors(widget.initialLesson!);
      widget.onConsumeInitialData?.call();
    } else if (widget.initialCategoryId != null ||
        widget.initialLinkedTopicId != null) {
      if (widget.initialCategoryId != null) {
        _selectedCategoryId = widget.initialCategoryId;
      }
      if (widget.initialLinkedTopicId != null) {
        _linkedTopicId = widget.initialLinkedTopicId;
      }
      widget.onConsumeInitialData?.call();
    }
  }

  @override
  void didUpdateWidget(covariant JsonEditorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTopic != null &&
        widget.initialTopic != oldWidget.initialTopic) {
      _domain = EditorDomain.cards;
      _loadTopicIntoEditors(widget.initialTopic!);
      _tabController.animateTo(0);
      widget.onConsumeInitialData?.call();
    } else if (widget.initialLesson != null &&
        widget.initialLesson != oldWidget.initialLesson) {
      _domain = EditorDomain.school;
      _loadLessonIntoEditors(widget.initialLesson!);
      _tabController.animateTo(0);
      widget.onConsumeInitialData?.call();
    } else if (widget.initialCategoryId != oldWidget.initialCategoryId ||
        widget.initialLinkedTopicId != oldWidget.initialLinkedTopicId ||
        widget.initialDomain != oldWidget.initialDomain) {
      setState(() {
        _domain = widget.initialDomain;
        if (widget.initialCategoryId != null) {
          _selectedCategoryId = widget.initialCategoryId;
        }
        if (widget.initialDomain == EditorDomain.school &&
            widget.initialLesson == null) {
          _resetVisualSchoolBuilder();
          _linkedTopicId = widget.initialLinkedTopicId;
          final linkedTopic = _linkedTopicId != null
              ? widget.store.topicById(_linkedTopicId!)
              : null;
          if (linkedTopic != null) {
            _schoolTitleCtrl.text = 'Clase · ${linkedTopic.title}';
          }
        }
      });
      if (widget.initialCategoryId != null ||
          widget.initialLinkedTopicId != null) {
        widget.onConsumeInitialData?.call();
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _visualTitleCtrl.dispose();
    _visualCourseCtrl.dispose();
    _visualSectionCtrl.dispose();
    _visualDescriptionCtrl.dispose();
    for (final row in _visualCards) {
      row.dispose();
    }
    _rawCardJsonCtrl.dispose();
    _importCardTitleOverrideCtrl.dispose();

    _schoolTitleCtrl.dispose();
    _schoolDescCtrl.dispose();
    _schoolProfNameCtrl.dispose();
    for (final row in _visualDialogues) {
      row.dispose();
    }
    _rawSchoolJsonCtrl.dispose();
    _importSchoolTitleOverrideCtrl.dispose();
    super.dispose();
  }

  // ==================== DIALOGO CREAR / EDITAR ASIGNATURA ====================

  /// Muestra un diálogo limpio para **crear una asignatura nueva** o **editar una existente**,
  /// eligiendo entre los **30 sprites creativos de colores** de [AppIcons.sprites].
  Future<void> _showSubjectDialog({StudyCategory? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    var selectedIcon = existing?.icon ?? 'school';
    var selectedColor = existing?.colorHex ??
        AppIcons.spriteForKey(selectedIcon).defaultColorHex;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(
            existing == null ? 'Crear nueva asignatura' : 'Editar asignatura',
          ),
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
                            hintText: 'Ej: Astronomía, Historia, Química...',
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
                      hintText: '¿Qué temas incluirás en esta asignatura?',
                    ),
                  ),
                  const SizedBox(height: 14),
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
                          onTap: () => setDlgState(() {
                            selectedIcon = spec.key;
                            selectedColor = spec.defaultColorHex;
                          }),
                          child: SubjectSpriteIcon(
                            iconKey: spec.key,
                            size: 40,
                            selected: isSelected,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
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
                        onTap: () => setDlgState(() => selectedColor = hex),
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
              child: Text(
                existing == null ? 'Crear asignatura' : 'Guardar cambios',
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && titleCtrl.text.trim().isNotEmpty) {
      if (existing == null) {
        final created = await widget.store.createCategory(
          title: titleCtrl.text.trim(),
          description: descCtrl.text.trim(),
          icon: selectedIcon,
          colorHex: selectedColor,
        );
        if (mounted) {
          setState(() {
            _selectedCategoryId = created.id;
            _editingTopicId = null;
            _editingLessonId = null;
            _linkedTopicId = null;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Asignatura "${created.title}" creada.')),
          );
        }
      } else {
        await widget.store.updateCategory(
          id: existing.id,
          title: titleCtrl.text.trim(),
          description: descCtrl.text.trim(),
          icon: selectedIcon,
          colorHex: selectedColor,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Asignatura "${titleCtrl.text.trim()}" actualizada.'),
            ),
          );
        }
      }
    }

    titleCtrl.dispose();
    descCtrl.dispose();
  }

  /// Abre un selector modal buscable para elegir cómodamente entre las **50 animaciones**.
  Future<void> _showAnimationPickerModal(_EditableDialogueRow row) async {
    var search = '';
    final chosen = await showDialog<ProfessorAnimation>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final q = search.trim().toLowerCase();
          final matches = ProfessorAnimation.values.where((a) {
            if (q.isEmpty) return true;
            return a.label.toLowerCase().contains(q) ||
                a.key.toLowerCase().contains(q) ||
                a.shortHint.toLowerCase().contains(q);
          }).toList();

          return AlertDialog(
            title: const Text('Elige animación del Profesor Memo (50)'),
            content: SizedBox(
              width: 520,
              height: 430,
              child: Column(
                children: [
                  TextField(
                    onChanged: (v) => setDlgState(() => search = v),
                    decoration: const InputDecoration(
                      hintText: 'Buscar animación (ej: Memi, chef, surf, robot...)',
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
                        final selected = anim == row.animation;
                        return ListTile(
                          selected: selected,
                          leading: CircleAvatar(
                            backgroundColor: anim.color.withValues(alpha: 0.16),
                            child: Icon(anim.icon, color: anim.color, size: 20),
                          ),
                          title: Text(
                            '${anim.label} (${anim.key})',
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
                              ? Icon(Icons.check_circle_rounded, color: anim.color)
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
                child: const Text('Cerrar'),
              ),
            ],
          );
        },
      ),
    );

    if (chosen != null && mounted) {
      setState(() => row.animation = chosen);
    }
  }

  // ==================== HELPERS DE TARJETAS ====================

  /// Precarga un [StudyTopic] existente en ambos formularios (visual y código JSON).
  void _loadTopicIntoEditors(StudyTopic topic) {
    _editingTopicId = topic.id;
    _selectedCategoryId = topic.categoryId;
    _importCardTitleOverrideCtrl.text = topic.title;
    _rawCardJsonCtrl.text = topic.toPrettyPortableJson();
    _validateRawCardJson();

    _visualTitleCtrl.text = topic.title;
    _visualCourseCtrl.text = topic.metadata.course;
    _visualSectionCtrl.text = topic.metadata.section;
    _visualDescriptionCtrl.text = topic.metadata.description;

    for (final row in _visualCards) {
      row.dispose();
    }
    _visualCards.clear();
    for (final card in topic.cards) {
      _visualCards.add(
        _EditableCardRow(concept: card.concept, definition: card.definition),
      );
    }
    if (_visualCards.isEmpty) {
      _visualCards.add(_EditableCardRow());
    }
  }

  /// Limpia el constructor visual de tarjetas dejándolo listo para un tema nuevo.
  void _resetVisualCardBuilder() {
    _editingTopicId = null;
    _visualTitleCtrl.clear();
    _visualCourseCtrl.clear();
    _visualSectionCtrl.clear();
    _visualDescriptionCtrl.clear();
    for (final row in _visualCards) {
      row.dispose();
    }
    _visualCards
      ..clear()
      ..add(_EditableCardRow())
      ..add(_EditableCardRow());
  }

  /// Valida en vivo el texto del editor JSON de tarjetas contra el esquema Memorix.
  void _validateRawCardJson() {
    final catId = _selectedCategoryId ?? 'general';
    final result = MemorixRepository.parsePortableTopicJson(
      _rawCardJsonCtrl.text,
      categoryId: catId,
      customId: _editingTopicId,
      titleOverride: _importCardTitleOverrideCtrl.text.trim().isEmpty
          ? null
          : _importCardTitleOverrideCtrl.text.trim(),
    );
    setState(() => _liveCardParseResult = result);
  }

  /// Construye un [StudyTopic] a partir de las filas completadas en el creador visual.
  StudyTopic? _buildTopicFromVisual() {
    final catId = _selectedCategoryId;
    if (catId == null) return null;

    final cards = <Flashcard>[];
    for (var i = 0; i < _visualCards.length; i++) {
      final concept = _visualCards[i].conceptCtrl.text.trim();
      final def = _visualCards[i].definitionCtrl.text.trim();
      if (concept.isEmpty && def.isEmpty) continue;
      if (concept.isEmpty || def.isEmpty) return null;
      cards.add(
        Flashcard(
          id: '${cards.length + 1}',
          concept: concept,
          definition: def,
        ),
      );
    }
    if (cards.isEmpty) return null;

    final title = _visualTitleCtrl.text.trim().isEmpty
        ? 'Temario creado en Memorix'
        : _visualTitleCtrl.text.trim();
    final cat = widget.store.categoryById(catId);
    final course = _visualCourseCtrl.text.trim().isEmpty
        ? (cat?.title ?? 'General')
        : _visualCourseCtrl.text.trim();
    final section = _visualSectionCtrl.text.trim().isEmpty
        ? title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        : _visualSectionCtrl.text.trim();

    return StudyTopic(
      id: _editingTopicId ?? 'custom_${DateTime.now().millisecondsSinceEpoch}',
      categoryId: catId,
      title: title,
      metadata: TopicMetadata(
        course: course,
        section: section,
        title: title,
        description: _visualDescriptionCtrl.text.trim(),
      ),
      cards: cards,
      isCustom: true,
    );
  }

  /// Valida y persiste el temario creado en el formulario visual sin escribir JSON.
  Future<StudyTopic?> _saveCardsFromVisual({bool silent = false}) async {
    final topic = _buildTopicFromVisual();
    if (topic == null) {
      if (!silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Selecciona una asignatura y completa al menos 1 tarjeta con Concepto y Definición.',
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return null;
    }

    await widget.store.saveCustomTopic(topic);
    setState(() {
      _editingTopicId = topic.id;
      _rawCardJsonCtrl.text = topic.toPrettyPortableJson();
      _importCardTitleOverrideCtrl.text = topic.title;
    });
    _validateRawCardJson();

    if (mounted && !silent) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Tema "${topic.title}" guardado con ${topic.cards.length} tarjetas.',
          ),
        ),
      );
    }
    return topic;
  }

  /// Valida y persiste el temario pegado o importado en el editor de código JSON.
  Future<void> _saveCardsFromRawJson() async {
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Crea o selecciona primero una asignatura.')),
      );
      return;
    }
    _validateRawCardJson();
    final parsed = _liveCardParseResult;
    if (parsed == null || !parsed.isValid || parsed.topic == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(parsed?.error ?? 'Revisa el formato del JSON.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    await widget.store.saveCustomTopic(parsed.topic!);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Tema "${parsed.topic!.title}" guardado (${parsed.topic!.cards.length} tarjetas).',
          ),
        ),
      );
    }
  }

  /// Abre directamente la edición o creación de la clase del Profesor Memo para [topic].
  void _openProfessorClassForTopic(StudyTopic topic) {
    final existingLesson = widget.store.lessonForTopic(topic.id);
    setState(() {
      _domain = EditorDomain.school;
      _selectedCategoryId = topic.categoryId;
      if (existingLesson != null) {
        _loadLessonIntoEditors(existingLesson);
      } else {
        _resetVisualSchoolBuilder();
        _linkedTopicId = topic.id;
        _schoolTitleCtrl.text = 'Clase: ${topic.title}';
        _schoolDescCtrl.text =
            'Explicación del Profesor Memo sobre ${topic.title}.';
      }
    });
    _tabController.animateTo(0);
  }

  // ==================== HELPERS DE ESCUELA ====================

  /// Precarga una [SchoolLesson] existente en el creador visual y en el editor JSON.
  void _loadLessonIntoEditors(SchoolLesson lesson) {
    _editingLessonId = lesson.id;
    _selectedCategoryId = lesson.categoryId;
    _linkedTopicId = lesson.topicId;
    _schoolTitleCtrl.text = lesson.title;
    _schoolDescCtrl.text = lesson.description;
    _schoolProfNameCtrl.text = lesson.professorName;

    for (final row in _visualDialogues) {
      row.dispose();
    }
    _visualDialogues.clear();
    for (final d in lesson.dialogues) {
      _visualDialogues.add(
        _EditableDialogueRow(
          animation: d.animation,
          boardTitle: d.boardTitle,
          text: d.text,
        ),
      );
    }
    if (_visualDialogues.isEmpty) {
      _visualDialogues.add(
        _EditableDialogueRow(animation: ProfessorAnimation.greeting),
      );
    }

    _importSchoolTitleOverrideCtrl.text = lesson.title;
    _rawSchoolJsonCtrl.text = lesson.toPrettyPortableJson();
    _validateRawSchoolJson();
  }

  /// Restablece el creador visual de Escuela con 2 diálogos iniciales de ejemplo.
  void _resetVisualSchoolBuilder() {
    _editingLessonId = null;
    _linkedTopicId = null;
    _schoolTitleCtrl.clear();
    _schoolDescCtrl.clear();
    _schoolProfNameCtrl.text = 'Profesor Memo';
    for (final row in _visualDialogues) {
      row.dispose();
    }
    _visualDialogues
      ..clear()
      ..add(
        _EditableDialogueRow(
          animation: ProfessorAnimation.greeting,
          boardTitle: 'BIENVENIDOS',
          text: '',
        ),
      )
      ..add(
        _EditableDialogueRow(
          animation: ProfessorAnimation.explaining,
          boardTitle: 'IDEA CLAVE',
          text: '',
        ),
      );
  }

  /// Valida en vivo el JSON de una clase de Escuela (`metadata` + `dialogues`).
  void _validateRawSchoolJson() {
    final catId = _selectedCategoryId ?? 'general';
    final result = MemorixRepository.parsePortableSchoolLessonJson(
      _rawSchoolJsonCtrl.text,
      categoryId: catId,
      customId: _editingLessonId,
      titleOverride: _importSchoolTitleOverrideCtrl.text.trim().isEmpty
          ? null
          : _importSchoolTitleOverrideCtrl.text.trim(),
    );
    setState(() => _liveSchoolParseResult = result);
  }

  /// Construye una [SchoolLesson] con las animaciones, tema enlazado y textos visuales.
  SchoolLesson? _buildLessonFromVisual() {
    final catId = _selectedCategoryId;
    if (catId == null) return null;

    final dialogues = <ProfessorDialogue>[];
    for (var i = 0; i < _visualDialogues.length; i++) {
      final row = _visualDialogues[i];
      final txt = row.textCtrl.text.trim();
      if (txt.isEmpty) continue;
      dialogues.add(
        ProfessorDialogue(
          id: '${dialogues.length + 1}',
          animation: row.animation,
          boardTitle: row.boardTitleCtrl.text.trim(),
          text: txt,
        ),
      );
    }
    if (dialogues.isEmpty) return null;

    final title = _schoolTitleCtrl.text.trim().isEmpty
        ? 'Nueva clase del profesor'
        : _schoolTitleCtrl.text.trim();
    final prof = _schoolProfNameCtrl.text.trim().isEmpty
        ? 'Profesor Memo'
        : _schoolProfNameCtrl.text.trim();

    return SchoolLesson(
      id: _editingLessonId ?? 'school_${DateTime.now().millisecondsSinceEpoch}',
      categoryId: catId,
      topicId: _linkedTopicId,
      title: title,
      description: _schoolDescCtrl.text.trim(),
      professorName: prof,
      dialogues: dialogues,
      isCustom: true,
    );
  }

  /// Guarda la clase creada visualmente y opcionalmente abre el aula Flame al instante.
  Future<void> _saveSchoolFromVisual({bool openPreview = false}) async {
    final lesson = _buildLessonFromVisual();
    if (lesson == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Selecciona una asignatura y escribe al menos 1 diálogo del profesor.',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    await widget.store.saveCustomSchoolLesson(lesson);
    setState(() {
      _editingLessonId = lesson.id;
      _rawSchoolJsonCtrl.text = lesson.toPrettyPortableJson();
      _importSchoolTitleOverrideCtrl.text = lesson.title;
    });
    _validateRawSchoolJson();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Clase "${lesson.title}" guardada con ${lesson.dialogues.length} diálogos.',
        ),
      ),
    );

    if (openPreview) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProfessorClassroomScreen(
            store: widget.store,
            lesson: lesson,
          ),
        ),
      );
    }
  }

  /// Guarda la clase escolar importada o escrita en el modo JSON.
  Future<void> _saveSchoolFromRawJson() async {
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Crea o selecciona primero una asignatura.')),
      );
      return;
    }
    _validateRawSchoolJson();
    final parsed = _liveSchoolParseResult;
    if (parsed == null || !parsed.isValid || parsed.lesson == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(parsed?.error ?? 'Revisa el JSON de la clase.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final toSave = parsed.lesson!.copyWith(
      topicId: _linkedTopicId ?? parsed.lesson!.topicId,
    );
    await widget.store.saveCustomSchoolLesson(toSave);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Clase "${toSave.title}" guardada (${toSave.dialogues.length} diálogos).',
          ),
        ),
      );
    }
  }

  // ==================== ARCHIVOS Y PREVIEW JSON ====================

  /// Abre el selector nativo de archivos `.json`.
  Future<void> _pickJsonFile({required bool forSchool}) async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final content = utf8.decode(bytes);
      final cleanName =
          file.name.replaceAll(RegExp(r'\.json$', caseSensitive: false), '');

      setState(() {
        if (forSchool) {
          _rawSchoolJsonCtrl.text = content;
          if (_importSchoolTitleOverrideCtrl.text.trim().isEmpty) {
            _importSchoolTitleOverrideCtrl.text = cleanName;
          }
        } else {
          _rawCardJsonCtrl.text = content;
          if (_importCardTitleOverrideCtrl.text.trim().isEmpty) {
            _importCardTitleOverrideCtrl.text = cleanName;
          }
        }
      });

      if (forSchool) {
        _validateRawSchoolJson();
      } else {
        _validateRawCardJson();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Archivo "${file.name}" cargado.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al abrir archivo: $e')),
        );
      }
    }
  }

  /// Abre un diálogo cercano con **Memi** explicando en lenguaje cotidiano
  /// qué es esta sección avanzada (archivo JSON) y cómo editarla sin romper nada.
  void _showMemiAdvancedHelpDialog({required bool forSchool}) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            MemiMascot(size: 46, mood: MemiMood.creating),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Memi te explica el Modo Avanzado',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    forSchool
                        ? 'Esta zona es para personas con conocimientos técnicos que quieren escribir o cargar una clase entera del Profesor Memo de golpe usando un archivo de texto ordenado (llamado JSON).'
                        : 'Esta zona es para personas con conocimientos técnicos que quieren escribir, copiar o cargar muchas tarjetas de golpe usando un archivo de texto ordenado (llamado JSON).',
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  '¿Cómo editar aquí sin liarla? (En palabras normales):',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppTheme.primaryDark,
                  ),
                ),
                const SizedBox(height: 10),
                const _PlainTipRow(
                  number: '1',
                  text:
                      'Cambia solo el texto que está dentro de las comillas " ". Por ejemplo, el título, tus preguntas o tus respuestas.',
                ),
                const SizedBox(height: 8),
                const _PlainTipRow(
                  number: '2',
                  text:
                      'No borres las llaves { }, los corchetes [ ], los dos puntos : ni las comas , que separan cada bloque. Son las "cajitas" que ordenan tus datos.',
                ),
                const SizedBox(height: 8),
                const _PlainTipRow(
                  number: '3',
                  text:
                      'Mira el aviso de color encima del texto: si sale VERDE todo está perfecto para guardar; si sale ROJO te avisa qué falta. Y si te pierdes, pulsa "Plantilla" para empezar limpio.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Consejo de Memi: si prefieres crear todo con botones sencillos sin tocar nada de esto, usa siempre la pestaña "Modo Fácil".',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontStyle: FontStyle.italic,
                    color: AppTheme.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _tabController.animateTo(0);
            },
            child: const Text('Ir a Modo Fácil'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('¡Entendido, Memi!'),
          ),
        ],
      ),
    );
  }

  /// Da formato legible (sangría de 2 espacios) al contenido de un editor avanzado.
  void _formatJsonController(
    TextEditingController ctrl,
    VoidCallback revalidate,
  ) {
    try {
      final decoded = jsonDecode(ctrl.text);
      const encoder = JsonEncoder.withIndent('  ');
      setState(() => ctrl.text = encoder.convert(decoded));
      revalidate();
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Corrige primero los errores de sintaxis JSON.'),
        ),
      );
    }
  }

  /// Muestra el JSON generado en un modal oscuro con botón de copia y salto al editor de código.
  void _showGeneratedJsonModal(
    String title,
    String prettyJson,
    VoidCallback onOpenInCode,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 620,
          height: 380,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                prettyJson,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  color: Color(0xFFE2E8F0),
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: prettyJson));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('JSON copiado al portapapeles.')),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copiar JSON'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onOpenInCode();
            },
            child: const Text('Abrir en modo JSON'),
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
    final categories = widget.store.categories;
    if (categories.isEmpty) {
      _selectedCategoryId = null;
    } else if (_selectedCategoryId == null ||
        !categories.any((c) => c.id == _selectedCategoryId)) {
      _selectedCategoryId = categories.first.id;
    }

    final isSubjects = _domain == EditorDomain.subjects;
    final isSchool = _domain == EditorDomain.school;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1020),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cabecera compacta (nunca desborda ni en 320x640).
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MEMORIX · ESTUDIO DE CREACIÓN Y EDICIÓN',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppTheme.primary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isSubjects
                          ? 'Gestiona tus asignaturas'
                          : isSchool
                              ? 'Crea o edita clases del Profesor Memo'
                              : 'Crea o edita temas y tarjetas',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Selector de 3 dominios claros: Asignaturas | Tarjetas | Escuela.
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<EditorDomain>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: EditorDomain.subjects,
                            icon: Icon(Icons.folder_special_rounded, size: 17),
                            label: Text(
                              'Asignaturas',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          ButtonSegment(
                            value: EditorDomain.cards,
                            icon: Icon(Icons.style_rounded, size: 17),
                            label: Text(
                              'Tarjetas',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          ButtonSegment(
                            value: EditorDomain.school,
                            icon: Icon(Icons.school_rounded, size: 17),
                            label: Text(
                              'Escuela',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        selected: {_domain},
                        onSelectionChanged: (sel) {
                          setState(() => _domain = sel.first);
                        },
                      ),
                    ),

                    if (!isSubjects) ...[
                      const SizedBox(height: 10),
                      // Selector de Asignatura destino + botón "+ Nueva" siempre a mano.
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              key: ValueKey('editor_cat_$_selectedCategoryId'),
                              initialValue: _selectedCategoryId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Asignatura',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                              items: categories
                                  .map(
                                    (c) => DropdownMenuItem(
                                      value: c.id,
                                      child: Text(
                                        c.title,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                setState(() {
                                  _selectedCategoryId = val;
                                  _editingTopicId = null;
                                  _editingLessonId = null;
                                  _linkedTopicId = null;
                                });
                                _validateRawCardJson();
                                _validateRawSchoolJson();
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.tonalIcon(
                            onPressed: () => _showSubjectDialog(),
                            icon: const Icon(Icons.create_new_folder_outlined, size: 18),
                            label: const Text('Nueva'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Pestaña 0: Modo Fácil (por defecto) | Pestaña 1: Modo Avanzado.
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: TabBar(
                          controller: _tabController,
                          dividerColor: Colors.transparent,
                          indicatorSize: TabBarIndicatorSize.tab,
                          indicator: BoxDecoration(
                            color: AppTheme.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          labelColor: AppTheme.primary,
                          unselectedLabelColor: AppTheme.textMuted,
                          labelStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                          tabs: [
                            Tab(
                              text: isSchool
                                  ? 'Modo Fácil (Diálogos)'
                                  : 'Modo Fácil',
                            ),
                            const Tab(
                              text: 'Modo Avanzado',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              Expanded(
                child: isSubjects
                    ? _buildSubjectsManagerTab()
                    : TabBarView(
                        controller: _tabController,
                        children: isSchool
                            ? [_buildVisualSchoolTab(), _buildRawSchoolJsonTab()]
                            : [_buildVisualCardsTab(), _buildRawCardsJsonTab()],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== DOMINIO 1: GESTOR DE ASIGNATURAS ====================

  /// Vista dedicada para crear, editar o eliminar asignaturas y saltar a sus temas/clases.
  Widget _buildSubjectsManagerTab() {
    final categories = widget.store.categories;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        const MemiCompanionBar(
          mood: MemiMood.creating,
          message:
              'Aquí creas nuevas asignaturas o editas su nombre, icono y color. Luego añade temas y clases del Profesor Memo a cada una.',
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => _showSubjectDialog(),
            icon: const Icon(Icons.create_new_folder_rounded),
            label: const Text('Crear asignatura nueva'),
          ),
        ),
        const SizedBox(height: 16),
        if (categories.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Aún no tienes asignaturas. Pulsa "Crear asignatura nueva" para empezar.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textMuted),
              ),
            ),
          )
        else
          ...categories.map((cat) {
            final accent = AppIcons.colorFromHex(cat.colorHex);
            final lessonsCount = widget.store.lessonsForCategory(cat.id).length;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          SubjectSpriteIcon(
                            iconKey: cat.icon,
                            colorHex: cat.colorHex,
                            size: 46,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cat.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  '${cat.topics.length} temas · ${cat.totalCards} tarjetas · $lessonsCount clases',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (cat.description.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          cat.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _showSubjectDialog(existing: cat),
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Editar asignatura'),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () {
                              setState(() {
                                _selectedCategoryId = cat.id;
                                _resetVisualCardBuilder();
                                _domain = EditorDomain.cards;
                              });
                              _tabController.animateTo(0);
                            },
                            icon: const Icon(Icons.style_outlined, size: 16),
                            label: const Text('+ Tema / Tarjetas'),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () {
                              setState(() {
                                _selectedCategoryId = cat.id;
                                _resetVisualSchoolBuilder();
                                _domain = EditorDomain.school;
                              });
                              _tabController.animateTo(0);
                            },
                            icon: const Icon(Icons.school_outlined, size: 16),
                            label: const Text('+ Clase Profesor Memo'),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.redAccent,
                              side: BorderSide(
                                color: Colors.redAccent.withValues(alpha: 0.4),
                              ),
                            ),
                            onPressed: () async {
                              final ok = await showDoubleConfirmDeleteDialog(
                                context,
                                itemLabel: cat.title,
                                warningDetail:
                                    'Se eliminarán sus ${cat.topics.length} temas (${cat.totalCards} tarjetas) y $lessonsCount clases.',
                              );
                              if (ok) {
                                await widget.store.deleteCategory(cat.id);
                              }
                            },
                            icon: const Icon(Icons.delete_outline_rounded, size: 16),
                            label: const Text('Eliminar'),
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
    );
  }

  // ==================== DOMINIO 2: VISUAL CARDS (DEFAULT) ====================

  /// Pestaña 0 (por defecto): Creador y editor visual de temas y tarjetas sin JSON.
  Widget _buildVisualCardsTab() {
    final activeCategory = _selectedCategoryId != null
        ? widget.store.categoryById(_selectedCategoryId!)
        : null;
    final existingTopics = activeCategory?.topics ?? const <StudyTopic>[];
    final currentEditingTopic =
        _editingTopicId != null ? widget.store.topicById(_editingTopicId!) : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        const MemiCompanionBar(
          mood: MemiMood.creating,
          message:
              'Elige un tema existente para editar o borrar tarjetas sueltas, o crea uno nuevo y enlázale una clase del Profesor Memo.',
        ),
        const SizedBox(height: 12),

        // Selector para editar tema existente o crear uno nuevo.
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  key: ValueKey('pick_topic_${_selectedCategoryId}_$_editingTopicId'),
                  initialValue: existingTopics.any((t) => t.id == _editingTopicId)
                      ? _editingTopicId
                      : '__new__',
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Tema a crear o editar',
                    prefixIcon: Icon(Icons.topic_outlined),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: '__new__',
                      child: Text('+ Crear tema nuevo en esta asignatura'),
                    ),
                    ...existingTopics.map(
                      (t) => DropdownMenuItem(
                        value: t.id,
                        child: Text(
                          'Editar: ${t.title} (${t.cards.length} tarjetas)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    if (val == null || val == '__new__') {
                      setState(() => _resetVisualCardBuilder());
                    } else {
                      final found = existingTopics.firstWhere((t) => t.id == val);
                      setState(() => _loadTopicIntoEditors(found));
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _visualTitleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Título del tema *',
                    hintText: 'Ej: 04. Agujeros de Gusano',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _visualDescriptionCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Descripción breve',
                    hintText: '¿Qué vas a repasar en este tema?',
                  ),
                ),
                if (currentEditingTopic != null) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () =>
                            _openProfessorClassForTopic(currentEditingTopic),
                        icon: const Icon(Icons.school_rounded, size: 17),
                        label: Text(
                          widget.store.lessonForTopic(currentEditingTopic.id) !=
                                  null
                              ? 'Editar clase del Profesor Memo'
                              : 'Crear clase del Profesor Memo para este tema',
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: BorderSide(
                            color: Colors.redAccent.withValues(alpha: 0.4),
                          ),
                        ),
                        onPressed: () async {
                          final ok = await showDoubleConfirmDeleteDialog(
                            context,
                            itemLabel: currentEditingTopic.title,
                            warningDetail:
                                'Se borrarán sus ${currentEditingTopic.cards.length} tarjetas.',
                          );
                          if (ok) {
                            await widget.store
                                .deleteCustomTopic(currentEditingTopic.id);
                            if (mounted) {
                              setState(() => _resetVisualCardBuilder());
                            }
                          }
                        },
                        icon: const Icon(Icons.delete_forever_outlined, size: 17),
                        label: const Text('Eliminar tema'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        Row(
          children: [
            Expanded(
              child: Text(
                'Tarjetas (${_visualCards.length})',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: () => setState(() => _visualCards.add(_EditableCardRow())),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Añadir tarjeta'),
            ),
          ],
        ),
        const SizedBox(height: 10),

        ...List.generate(_visualCards.length, (index) {
          final row = _visualCards[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Tarjeta #${index + 1}',
                            style: const TextStyle(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (_visualCards.length > 1)
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.redAccent,
                            ),
                            onPressed: () {
                              setState(() {
                                final removed = _visualCards.removeAt(index);
                                removed.dispose();
                              });
                            },
                            icon: const Icon(Icons.delete_outline_rounded, size: 18),
                            label: const Text('Borrar'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: row.conceptCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Concepto',
                        hintText: 'Término o pregunta clave',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: row.definitionCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Definición',
                        hintText: 'Explicación, ejemplo o respuesta',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),

        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: () => _saveCardsFromVisual(),
              icon: const Icon(Icons.save_rounded, size: 18),
              label: const Text('Guardar tema y tarjetas'),
            ),
            FilledButton.tonalIcon(
              onPressed: () async {
                final saved = await _saveCardsFromVisual(silent: false);
                if (saved != null && mounted) {
                  _openProfessorClassForTopic(saved);
                }
              },
              icon: const Icon(Icons.school_rounded, size: 18),
              label: const Text('Guardar y crear clase'),
            ),
            OutlinedButton.icon(
              onPressed: () {
                final topic = _buildTopicFromVisual();
                if (topic == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Completa al menos 1 tarjeta para ver el JSON.'),
                    ),
                  );
                  return;
                }
                final pretty = topic.toPrettyPortableJson();
                _showGeneratedJsonModal('JSON de tarjetas generado', pretty, () {
                  setState(() {
                    _rawCardJsonCtrl.text = pretty;
                    _importCardTitleOverrideCtrl.text = topic.title;
                  });
                  _validateRawCardJson();
                  _tabController.animateTo(1);
                });
              },
              icon: const Icon(Icons.code_rounded, size: 18),
              label: const Text('Ver / Copiar JSON'),
            ),
          ],
        ),
      ],
    );
  }

  // ==================== DOMINIO 2: MODO JSON TARJETAS ====================

  /// Pestaña 1: Importador y editor de código JSON con **Memi** explicando el formato.
  Widget _buildRawCardsJsonTab() {
    final parse = _liveCardParseResult;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        Card(
          color: AppTheme.primary.withValues(alpha: 0.06),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.engineering_rounded,
                      color: AppTheme.primary,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Sección para usuarios con mayor conocimiento',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Aquí puedes importar o editar tarjetas de golpe mediante un archivo de texto estructurado.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textMuted,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () =>
                          _showMemiAdvancedHelpDialog(forSchool: false),
                      icon: const Icon(Icons.help_outline_rounded, size: 18),
                      label: const Text('¿Qué es esto? Pregúntale a Memi'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _tabController.animateTo(0),
                      icon: const Icon(Icons.arrow_back_rounded, size: 17),
                      label: const Text('Volver a Modo Fácil'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        const MemiCompanionBar(
          mood: MemiMood.creating,
          message:
              '¡Hola! Si no conoces este formato, pulsa el botón de arriba y te explico en 30 segundos y sin tecnicismos cómo editar aquí.',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => _pickJsonFile(forSchool: false),
              icon: const Icon(Icons.folder_open_rounded, size: 18),
              label: const Text('Cargar archivo'),
            ),
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _editingTopicId = null;
                  _importCardTitleOverrideCtrl.clear();
                  _rawCardJsonCtrl.text = MemorixRepository.sampleJsonTemplate();
                });
                _validateRawCardJson();
              },
              icon: const Icon(Icons.description_outlined, size: 18),
              label: const Text('Plantilla'),
            ),
            OutlinedButton.icon(
              onPressed: () =>
                  _formatJsonController(_rawCardJsonCtrl, _validateRawCardJson),
              icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
              label: const Text('Formatear'),
            ),
            OutlinedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _rawCardJsonCtrl.text));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('JSON copiado.')),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copiar'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _importCardTitleOverrideCtrl,
          onChanged: (_) => _validateRawCardJson(),
          decoration: const InputDecoration(
            labelText: 'Título visible (opcional)',
            hintText: 'Si lo dejas vacío, se usa metadata.title',
          ),
        ),
        const SizedBox(height: 12),
        if (parse != null)
          _ValidationBanner(
            isValid: parse.isValid,
            message: parse.isValid
                ? 'JSON válido · "${parse.topic!.title}" (${parse.topic!.cards.length} tarjetas)'
                : parse.error ?? 'JSON inválido',
          ),
        const SizedBox(height: 12),
        TextField(
          controller: _rawCardJsonCtrl,
          onChanged: (_) => _validateRawCardJson(),
          maxLines: 14,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 13,
            height: 1.4,
          ),
          decoration: const InputDecoration(
            labelText: 'Código JSON de tarjetas',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _saveCardsFromRawJson,
            icon: const Icon(Icons.save_rounded),
            label: const Text('Guardar temario JSON'),
          ),
        ),
      ],
    );
  }

  // ==================== DOMINIO 3: ESCUELA VISUAL (DEFAULT) ====================

  /// Pestaña 0 (por defecto): Creador y editor visual de clases del Profesor Memo.
  Widget _buildVisualSchoolTab() {
    final activeCategory = _selectedCategoryId != null
        ? widget.store.categoryById(_selectedCategoryId!)
        : null;
    final categoryTopics = activeCategory?.topics ?? const <StudyTopic>[];
    final categoryLessons = _selectedCategoryId != null
        ? widget.store.lessonsForCategory(_selectedCategoryId!)
        : const <SchoolLesson>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        const MemiCompanionBar(
          mood: MemiMood.listening,
          message:
              'Vincula tu clase a cualquier tema de la asignatura, añade o borra diálogos sueltos y elige entre las 50 animaciones del Profesor Memo.',
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.school_rounded, color: AppTheme.primary, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Datos de la clase del Profesor',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Selector para editar clase existente o crear una nueva.
                DropdownButtonFormField<String>(
                  key: ValueKey('pick_lesson_${_selectedCategoryId}_$_editingLessonId'),
                  initialValue:
                      categoryLessons.any((l) => l.id == _editingLessonId)
                          ? _editingLessonId
                          : '__new__',
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Clase a crear o editar',
                    prefixIcon: Icon(Icons.play_lesson_outlined),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: '__new__',
                      child: Text('+ Crear clase nueva del Profesor Memo'),
                    ),
                    ...categoryLessons.map(
                      (l) => DropdownMenuItem(
                        value: l.id,
                        child: Text(
                          'Editar: ${l.title} (${l.dialogues.length} diálogos)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    if (val == null || val == '__new__') {
                      setState(() => _resetVisualSchoolBuilder());
                    } else {
                      final found =
                          categoryLessons.firstWhere((l) => l.id == val);
                      setState(() => _loadLessonIntoEditors(found));
                    }
                  },
                ),
                const SizedBox(height: 10),

                // Selector de tema vinculado dentro de la asignatura.
                DropdownButtonFormField<String>(
                  key: ValueKey('link_topic_${_selectedCategoryId}_$_linkedTopicId'),
                  initialValue:
                      categoryTopics.any((t) => t.id == _linkedTopicId)
                          ? _linkedTopicId
                          : '__none__',
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Tema de la asignatura al que pertenece',
                    prefixIcon: Icon(Icons.link_rounded),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: '__none__',
                      child: Text('General de la asignatura (sin tema concreto)'),
                    ),
                    ...categoryTopics.map(
                      (t) => DropdownMenuItem(
                        value: t.id,
                        child: Text(
                          t.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _linkedTopicId =
                          (val == null || val == '__none__') ? null : val;
                    });
                  },
                ),
                const SizedBox(height: 10),

                TextField(
                  controller: _schoolTitleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Título de la clase *',
                    hintText: 'Ej: 01. Secretos del Sistema Solar',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _schoolDescCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Descripción breve',
                          hintText: '¿Qué explicará el profesor?',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _schoolProfNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Profesor',
                          hintText: 'Profesor Memo',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        Row(
          children: [
            Expanded(
              child: Text(
                'Diálogos (${_visualDialogues.length})',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: () {
                setState(() {
                  _visualDialogues.add(
                    _EditableDialogueRow(
                      animation: ProfessorAnimation.explaining,
                    ),
                  );
                });
              },
              icon: const Icon(Icons.add_comment_rounded, size: 18),
              label: const Text('Añadir diálogo'),
            ),
          ],
        ),
        const SizedBox(height: 10),

        ...List.generate(_visualDialogues.length, (index) {
          final row = _visualDialogues[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => _showAnimationPickerModal(row),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: row.animation.color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: row.animation.color.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    row.animation.icon,
                                    size: 15,
                                    color: row.animation.color,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      '#${index + 1} · ${row.animation.label}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: row.animation.color,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.expand_more_rounded,
                                    size: 16,
                                    color: row.animation.color,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        if (index > 0)
                          IconButton(
                            tooltip: 'Subir diálogo',
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              setState(() {
                                final item = _visualDialogues.removeAt(index);
                                _visualDialogues.insert(index - 1, item);
                              });
                            },
                            icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                          ),
                        if (index < _visualDialogues.length - 1)
                          IconButton(
                            tooltip: 'Bajar diálogo',
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              setState(() {
                                final item = _visualDialogues.removeAt(index);
                                _visualDialogues.insert(index + 1, item);
                              });
                            },
                            icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                          ),
                        if (_visualDialogues.length > 1)
                          IconButton(
                            tooltip: 'Borrar diálogo',
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              setState(() {
                                final removed = _visualDialogues.removeAt(index);
                                removed.dispose();
                              });
                            },
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.redAccent,
                              size: 19,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Animación: ${row.animation.shortHint} (pulsa la etiqueta para elegir entre 50)',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: row.animation.color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: row.boardTitleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Texto en la pizarra inteligente (opcional)',
                        hintText: 'Ej: REACCIÓN DE MAILLARD',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: row.textCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Mensaje del diálogo del profesor *',
                        hintText: 'Escribe lo que dirá el Profesor Memo...',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),

        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: () => _saveSchoolFromVisual(openPreview: true),
              icon: const Icon(Icons.play_arrow_rounded, size: 19),
              label: const Text('Guardar y probar en Escuela'),
            ),
            FilledButton.tonalIcon(
              onPressed: () => _saveSchoolFromVisual(openPreview: false),
              icon: const Icon(Icons.save_rounded, size: 18),
              label: const Text('Solo guardar'),
            ),
            OutlinedButton.icon(
              onPressed: () {
                final lesson = _buildLessonFromVisual();
                if (lesson == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Escribe al menos 1 diálogo para generar el JSON.'),
                    ),
                  );
                  return;
                }
                final pretty = lesson.toPrettyPortableJson();
                _showGeneratedJsonModal('JSON de Escuela generado', pretty, () {
                  setState(() {
                    _rawSchoolJsonCtrl.text = pretty;
                    _importSchoolTitleOverrideCtrl.text = lesson.title;
                  });
                  _validateRawSchoolJson();
                  _tabController.animateTo(1);
                });
              },
              icon: const Icon(Icons.code_rounded, size: 18),
              label: const Text('Ver / Copiar JSON'),
            ),
            if (_editingLessonId != null)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: BorderSide(
                    color: Colors.redAccent.withValues(alpha: 0.4),
                  ),
                ),
                onPressed: () async {
                  final ok = await showDoubleConfirmDeleteDialog(
                    context,
                    itemLabel: _schoolTitleCtrl.text.trim().isEmpty
                        ? 'esta clase'
                        : _schoolTitleCtrl.text.trim(),
                    warningDetail:
                        'Se eliminarán todos los diálogos de esta clase de Escuela.',
                  );
                  if (ok && _editingLessonId != null) {
                    await widget.store
                        .deleteCustomSchoolLesson(_editingLessonId!);
                    if (mounted) {
                      setState(() => _resetVisualSchoolBuilder());
                    }
                  }
                },
                icon: const Icon(Icons.delete_forever_outlined, size: 18),
                label: const Text('Eliminar clase'),
              ),
          ],
        ),
      ],
    );
  }

  // ==================== DOMINIO 3: MODO AVANZADO CLASES ====================

  /// Pestaña 1: Editor avanzado para clases del Profesor Memo con botón de ayuda de Memi.
  Widget _buildRawSchoolJsonTab() {
    final parse = _liveSchoolParseResult;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        Card(
          color: AppTheme.primary.withValues(alpha: 0.06),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.engineering_rounded,
                      color: AppTheme.primary,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Sección para usuarios con mayor conocimiento',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Aquí puedes editar o importar diálogos completos del Profesor Memo usando un archivo de texto estructurado.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textMuted,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () =>
                          _showMemiAdvancedHelpDialog(forSchool: true),
                      icon: const Icon(Icons.help_outline_rounded, size: 18),
                      label: const Text('¿Qué es esto? Pregúntale a Memi'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _tabController.animateTo(0),
                      icon: const Icon(Icons.arrow_back_rounded, size: 17),
                      label: const Text('Volver a Modo Fácil'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        const MemiCompanionBar(
          mood: MemiMood.creating,
          message:
              '¡Hola! Si entras aquí por curiosidad, pulsa el botón de arriba y te cuento de forma sencilla cómo funciona este formato.',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => _pickJsonFile(forSchool: true),
              icon: const Icon(Icons.folder_open_rounded, size: 18),
              label: const Text('Cargar archivo'),
            ),
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _editingLessonId = null;
                  _importSchoolTitleOverrideCtrl.clear();
                  _rawSchoolJsonCtrl.text =
                      MemorixRepository.sampleSchoolLessonJsonTemplate();
                });
                _validateRawSchoolJson();
              },
              icon: const Icon(Icons.description_outlined, size: 18),
              label: const Text('Plantilla Escuela'),
            ),
            OutlinedButton.icon(
              onPressed: () => _formatJsonController(
                _rawSchoolJsonCtrl,
                _validateRawSchoolJson,
              ),
              icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
              label: const Text('Formatear'),
            ),
            OutlinedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _rawSchoolJsonCtrl.text));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('JSON de Escuela copiado.')),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copiar'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '50 animaciones válidas en "animation": ${ProfessorAnimation.values.map((a) => a.key).join(', ')}.',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryDark,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _importSchoolTitleOverrideCtrl,
          onChanged: (_) => _validateRawSchoolJson(),
          decoration: const InputDecoration(
            labelText: 'Título visible (opcional)',
            hintText: 'Si lo dejas vacío, se usa metadata.title',
          ),
        ),
        const SizedBox(height: 12),
        if (parse != null)
          _ValidationBanner(
            isValid: parse.isValid,
            message: parse.isValid
                ? 'JSON de Escuela válido · "${parse.lesson!.title}" (${parse.lesson!.dialogues.length} diálogos)'
                : parse.error ?? 'JSON inválido',
          ),
        const SizedBox(height: 12),
        TextField(
          controller: _rawSchoolJsonCtrl,
          onChanged: (_) => _validateRawSchoolJson(),
          maxLines: 14,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 13,
            height: 1.4,
          ),
          decoration: const InputDecoration(
            labelText: 'Código JSON de clase para la Escuela',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _saveSchoolFromRawJson,
            icon: const Icon(Icons.save_rounded),
            label: const Text('Guardar clase JSON en Escuela'),
          ),
        ),
      ],
    );
  }
}

/// Fila numerada con explicación en lenguaje cotidiano dentro del diálogo de Memi.
class _PlainTipRow extends StatelessWidget {
  const _PlainTipRow({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Banner visual de estado que informa en tiempo real si el JSON es válido o tiene errores.
class _ValidationBanner extends StatelessWidget {
  const _ValidationBanner({
    required this.isValid,
    required this.message,
  });

  final bool isValid;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isValid
            ? AppTheme.accentMint.withValues(alpha: 0.12)
            : Colors.redAccent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isValid
              ? AppTheme.accentMint.withValues(alpha: 0.4)
              : Colors.redAccent.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
            color: isValid ? AppTheme.accentMint : Colors.redAccent,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
