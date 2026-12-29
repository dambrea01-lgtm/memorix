/// Estudio de creación visual por defecto (+ modo JSON) para Tarjetas y Escuela.
library;

import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';
import '../data/memorix_repository.dart';
import '../models/flashcard.dart';
import '../models/school_lesson.dart';
import '../models/study_topic.dart';
import '../state/memorix_store.dart';
import '../widgets/memi_mascot.dart';
import 'professor_classroom_screen.dart';

/// Dominio activo dentro del Estudio de Creación: tarjetas o clases de Escuela.
enum EditorDomain {
  /// Creación y edición de temarios de tarjetas de estudio (`StudyTopic`).
  cards,

  /// Creación y edición de clases animadas del profesor (`SchoolLesson`).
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

/// Pantalla del **Estudio de Creación** (Editor Visual por defecto + Modo JSON).
///
/// Soporta dos dominios conmutables en la cabecera:
/// 1. **Tarjetas de Estudio**: abre por defecto en el creador visual sin JSON
///    y ofrece como segunda pestaña la importación/edición directa en JSON.
/// 2. **Escuela (Diálogos del Profesor)**: abre por defecto en el creador
///    visual de diálogos con selector de las 20 animaciones de Flame, más una
///    segunda pestaña para crear o importar clases mediante JSON.
class JsonEditorScreen extends StatefulWidget {
  /// Crea la pantalla del editor con dominio y entidad inicial opcionales.
  const JsonEditorScreen({
    super.key,
    required this.store,
    this.initialDomain = EditorDomain.cards,
    this.initialTopic,
    this.initialLesson,
    this.onConsumeInitialData,
  });

  /// Almacén global donde se persisten los temarios y clases creadas.
  final MemorixStore store;

  /// Dominio mostrado inicialmente (`cards` o `school`).
  final EditorDomain initialDomain;

  /// Temario opcional precargado para editar.
  final StudyTopic? initialTopic;

  /// Lección de escuela opcional precargada para editar.
  final SchoolLesson? initialLesson;

  /// Callback notificado tras consumir [initialTopic] o [initialLesson].
  final VoidCallback? onConsumeInitialData;

  @override
  State<JsonEditorScreen> createState() => _JsonEditorScreenState();
}

/// Estado de [JsonEditorScreen] que coordina los modos visual y JSON en ambos dominios.
class _JsonEditorScreenState extends State<JsonEditorScreen>
    with SingleTickerProviderStateMixin {
  /// Tab 0 = Creador Visual (DEFAULT!), Tab 1 = Modo JSON (Importar / Código)
  late final TabController _tabController;

  late EditorDomain _domain;
  String? _selectedCategoryId;

  // --- CARDS STATE ---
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

  // --- SCHOOL LESSON STATE ---
  String? _editingLessonId;
  final TextEditingController _schoolTitleCtrl = TextEditingController();
  final TextEditingController _schoolDescCtrl = TextEditingController();
  final TextEditingController _schoolProfNameCtrl =
      TextEditingController(text: 'Prof. Memo');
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
    } else if (widget.initialDomain != oldWidget.initialDomain) {
      setState(() => _domain = widget.initialDomain);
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

  // ==================== CARDS HELPERS ====================

  /// Precarga un [StudyTopic] existente en ambos formularios (visual y código JSON).
  void _loadTopicIntoEditors(StudyTopic topic) {
    _editingTopicId = topic.isCustom ? topic.id : null;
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

  /// Limpia el constructor visual de tarjetas dejándolo listo con 2 filas vacías.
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
  Future<void> _saveCardsFromVisual() async {
    final topic = _buildTopicFromVisual();
    if (topic == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Completa al menos 1 tarjeta con Concepto y Definición para guardar.',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    await widget.store.saveCustomTopic(topic);
    setState(() {
      _rawCardJsonCtrl.text = topic.toPrettyPortableJson();
      _importCardTitleOverrideCtrl.text = topic.title;
    });
    _validateRawCardJson();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Temario "${topic.title}" guardado con ${topic.cards.length} tarjetas.',
          ),
        ),
      );
    }
  }

  /// Valida y persiste el temario pegado o importado en el editor de código JSON.
  Future<void> _saveCardsFromRawJson() async {
    if (_selectedCategoryId == null) return;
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
            'Temario "${parsed.topic!.title}" guardado (${parsed.topic!.cards.length} tarjetas).',
          ),
        ),
      );
    }
  }

  // ==================== SCHOOL HELPERS ====================

  /// Precarga una [SchoolLesson] existente en el creador visual y en el editor JSON.
  void _loadLessonIntoEditors(SchoolLesson lesson) {
    _editingLessonId = lesson.isCustom ? lesson.id : null;
    _selectedCategoryId = lesson.categoryId;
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
    _schoolTitleCtrl.clear();
    _schoolDescCtrl.clear();
    _schoolProfNameCtrl.text = 'Prof. Memo';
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

  /// Construye una [SchoolLesson] con las animaciones y textos del formulario visual.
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
        ? 'Prof. Memo'
        : _schoolProfNameCtrl.text.trim();

    return SchoolLesson(
      id: _editingLessonId ?? 'school_${DateTime.now().millisecondsSinceEpoch}',
      categoryId: catId,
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
            'Escribe al menos 1 diálogo del profesor para guardar la clase.',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    await widget.store.saveCustomSchoolLesson(lesson);
    setState(() {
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
    if (_selectedCategoryId == null) return;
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

    await widget.store.saveCustomSchoolLesson(parsed.lesson!);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Clase "${parsed.lesson!.title}" guardada (${parsed.lesson!.dialogues.length} diálogos).',
          ),
        ),
      );
    }
  }

  // ==================== SHARED FILE & JSON PREVIEW ====================

  /// Abre el selector nativo de archivos `.json` (compatible con web, escritorio y móvil).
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

  /// Da formato legible (sangría de 2 espacios) al contenido de un editor JSON.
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
  void _showGeneratedJsonModal(String title, String prettyJson, VoidCallback onOpenInCode) {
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

    final isSchool = _domain == EditorDomain.school;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1020),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MEMORIX · ESTUDIO DE CREACIÓN',
                      style: TextStyle(
                        color: AppTheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isSchool
                          ? 'Crea una clase para el Profesor'
                          : 'Crea tus tarjetas de estudio',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Domain Switcher: Cards vs School (etiquetas compactas para 320px+).
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<EditorDomain>(
                        segments: const [
                          ButtonSegment(
                            value: EditorDomain.cards,
                            icon: Icon(Icons.style_rounded, size: 18),
                            label: Text(
                              'Tarjetas',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          ButtonSegment(
                            value: EditorDomain.school,
                            icon: Icon(Icons.school_rounded, size: 18),
                            label: Text(
                              'Escuela (Profesor)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        selected: {_domain},
                        onSelectionChanged: (selection) {
                          setState(() => _domain = selection.first);
                        },
                      ),
                    ),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      key: ValueKey('editor_cat_$_selectedCategoryId'),
                      initialValue: _selectedCategoryId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Temática destino',
                        prefixIcon: Icon(Icons.folder_outlined),
                      ),
                      items: categories
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.title),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        setState(() => _selectedCategoryId = val);
                        _validateRawCardJson();
                        _validateRawSchoolJson();
                      },
                    ),
                    const SizedBox(height: 12),

                    // Visual First (Tab 0) vs JSON Mode (Tab 1)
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
                        labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                        tabs: [
                          Tab(
                            icon: const Icon(Icons.edit_note_rounded, size: 18),
                            text: isSchool
                                ? 'Creador Visual de Diálogos'
                                : 'Creador Visual (Sin JSON)',
                          ),
                          Tab(
                            icon: const Icon(Icons.data_object_rounded, size: 18),
                            text: isSchool
                                ? 'Modo JSON de Escuela'
                                : 'Modo JSON (Importar / Código)',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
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

  // ==================== TAB: VISUAL CARDS (DEFAULT) ====================

  /// Pestaña 0 (por defecto): Creador visual de tarjetas sin necesidad de tocar JSON.
  Widget _buildVisualCardsTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        const MemiCompanionBar(
          mood: MemiMood.creating,
          message:
              'Crea tarjetas visualmente sin tocar JSON, o cambia a Modo JSON cuando quieras importar/exportar.',
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Información del temario',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _visualTitleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Título del tema *',
                    hintText: 'Ej: 05. Concurrencia en Java',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _visualCourseCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Curso (opcional)',
                          hintText: 'Ej: Java Avanzado',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _visualSectionCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Sección / etiqueta',
                          hintText: 'Ej: concurrencia',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _visualDescriptionCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Descripción breve',
                    hintText: '¿Qué vas a repasar con estas tarjetas?',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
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
              onPressed: () {
                setState(() => _visualCards.add(_EditableCardRow()));
              },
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
                          IconButton(
                            tooltip: 'Eliminar tarjeta',
                            onPressed: () {
                              setState(() {
                                final removed = _visualCards.removeAt(index);
                                removed.dispose();
                              });
                            },
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.redAccent,
                              size: 20,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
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
              onPressed: _saveCardsFromVisual,
              icon: const Icon(Icons.save_rounded, size: 18),
              label: const Text('Guardar tarjetas'),
            ),
            OutlinedButton.icon(
              onPressed: () {
                final topic = _buildTopicFromVisual();
                if (topic == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Completa al menos 1 tarjeta para ver el JSON.',
                      ),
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
            OutlinedButton.icon(
              onPressed: () => setState(() => _resetVisualCardBuilder()),
              icon: const Icon(Icons.cleaning_services_outlined, size: 18),
              label: const Text('Limpiar'),
            ),
          ],
        ),
      ],
    );
  }

  // ==================== TAB: RAW CARDS JSON ====================

  /// Pestaña 1: Importador de archivos `.json` y editor de código para tarjetas.
  Widget _buildRawCardsJsonTab() {
    final parse = _liveCardParseResult;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => _pickJsonFile(forSchool: false),
              icon: const Icon(Icons.folder_open_rounded, size: 18),
              label: const Text('Cargar .json'),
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
          maxLines: 15,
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

  // ==================== TAB: VISUAL SCHOOL BUILDER (DEFAULT) ====================

  /// Pestaña 0 (por defecto): Creador visual de diálogos y animaciones del Prof. Memo.
  Widget _buildVisualSchoolTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        const MemiCompanionBar(
          mood: MemiMood.creating,
          message:
              'Añade, edita o borra diálogos del Prof. Memo eligiendo entre sus 20 animaciones (o importa JSON).',
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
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
                TextField(
                  controller: _schoolTitleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Título de la clase *',
                    hintText: 'Ej: 02. Secretos de Streams en Java',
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
                          labelText: 'Nombre del profesor',
                          hintText: 'Prof. Memo',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                'Diálogos y animaciones (${_visualDialogues.length})',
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
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: row.animation.color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  row.animation.icon,
                                  size: 14,
                                  color: row.animation.color,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    'Diálogo #${index + 1} · ${row.animation.label}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: row.animation.color,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        if (index > 0)
                          IconButton(
                            tooltip: 'Subir',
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
                            tooltip: 'Bajar',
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
                            tooltip: 'Eliminar diálogo',
                            onPressed: () {
                              setState(() {
                                final removed = _visualDialogues.removeAt(index);
                                removed.dispose();
                              });
                            },
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.redAccent,
                              size: 20,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Animación del profesor:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: ProfessorAnimation.values.map((anim) {
                        final selected = row.animation == anim;
                        return ChoiceChip(
                          avatar: Icon(
                            anim.icon,
                            size: 15,
                            color: selected ? Colors.white : anim.color,
                          ),
                          label: Text(
                            anim.label,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : AppTheme.textPrimary,
                            ),
                          ),
                          selected: selected,
                          selectedColor: anim.color,
                          onSelected: (_) {
                            setState(() => row.animation = anim);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      row.animation.shortHint,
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
                        hintText: 'Ej: WILL BE ABLE TO ✔',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: row.textCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Mensaje del profesor en el cuadro de diálogo *',
                        hintText:
                            'Escribe lo que dirá el profesor con este gesto...',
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
                      content: Text(
                        'Escribe al menos 1 diálogo para generar el JSON.',
                      ),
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
            OutlinedButton.icon(
              onPressed: () => setState(() => _resetVisualSchoolBuilder()),
              icon: const Icon(Icons.cleaning_services_outlined, size: 18),
              label: const Text('Limpiar'),
            ),
          ],
        ),
      ],
    );
  }

  // ==================== TAB: RAW SCHOOL JSON ====================

  /// Pestaña 1: Importador y editor directo de JSON para clases de la Escuela.
  Widget _buildRawSchoolJsonTab() {
    final parse = _liveSchoolParseResult;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => _pickJsonFile(forSchool: true),
              icon: const Icon(Icons.folder_open_rounded, size: 18),
              label: const Text('Cargar .json'),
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
            '20 animaciones válidas en "animation": ${ProfessorAnimation.values.map((a) => a.key).join(', ')}.',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryDark,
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
          maxLines: 15,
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
