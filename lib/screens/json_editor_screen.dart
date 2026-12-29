import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';
import '../data/memorix_repository.dart';
import '../models/flashcard.dart';
import '../models/study_topic.dart';
import '../state/memorix_store.dart';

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

class JsonEditorScreen extends StatefulWidget {
  const JsonEditorScreen({
    super.key,
    required this.store,
    this.initialTopic,
    this.onConsumeInitialTopic,
  });

  final MemorixStore store;
  final StudyTopic? initialTopic;
  final VoidCallback? onConsumeInitialTopic;

  @override
  State<JsonEditorScreen> createState() => _JsonEditorScreenState();
}

class _JsonEditorScreenState extends State<JsonEditorScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  String? _selectedCategoryId;
  String? _editingTopicId;

  // Tab 1: Raw JSON Import / Code Editor
  final TextEditingController _rawJsonCtrl = TextEditingController();
  final TextEditingController _importTitleOverrideCtrl = TextEditingController();
  TopicParseResult? _liveParseResult;

  // Tab 2: Visual JSON Builder
  final TextEditingController _visualTitleCtrl = TextEditingController();
  final TextEditingController _visualCourseCtrl = TextEditingController();
  final TextEditingController _visualSectionCtrl = TextEditingController();
  final TextEditingController _visualDescriptionCtrl = TextEditingController();
  final List<_EditableCardRow> _visualCards = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _selectedCategoryId = widget.store.selectedCategory?.id ??
        (widget.store.categories.isNotEmpty
            ? widget.store.categories.first.id
            : null);

    if (widget.initialTopic != null) {
      _loadTopicIntoEditors(widget.initialTopic!);
      widget.onConsumeInitialTopic?.call();
    } else {
      _resetVisualBuilder();
      _rawJsonCtrl.text = MemorixRepository.sampleJsonTemplate();
      _validateRawJson();
    }
  }

  @override
  void didUpdateWidget(covariant JsonEditorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTopic != null &&
        widget.initialTopic != oldWidget.initialTopic) {
      _loadTopicIntoEditors(widget.initialTopic!);
      widget.onConsumeInitialTopic?.call();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _rawJsonCtrl.dispose();
    _importTitleOverrideCtrl.dispose();
    _visualTitleCtrl.dispose();
    _visualCourseCtrl.dispose();
    _visualSectionCtrl.dispose();
    _visualDescriptionCtrl.dispose();
    for (final row in _visualCards) {
      row.dispose();
    }
    super.dispose();
  }

  void _loadTopicIntoEditors(StudyTopic topic) {
    _editingTopicId = topic.isCustom ? topic.id : null;
    _selectedCategoryId = topic.categoryId;
    _importTitleOverrideCtrl.text = topic.title;
    _rawJsonCtrl.text = topic.toPrettyPortableJson();
    _validateRawJson();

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

  void _resetVisualBuilder() {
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

  void _validateRawJson() {
    final catId = _selectedCategoryId ?? 'general';
    final result = MemorixRepository.parsePortableTopicJson(
      _rawJsonCtrl.text,
      categoryId: catId,
      customId: _editingTopicId,
      titleOverride: _importTitleOverrideCtrl.text.trim().isEmpty
          ? null
          : _importTitleOverrideCtrl.text.trim(),
    );
    setState(() {
      _liveParseResult = result;
    });
  }

  Future<void> _pickJsonFile() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final content = utf8.decode(bytes);
      setState(() {
        _rawJsonCtrl.text = content;
        if (_importTitleOverrideCtrl.text.trim().isEmpty) {
          _importTitleOverrideCtrl.text =
              file.name.replaceAll(RegExp(r'\.json$', caseSensitive: false), '');
        }
      });
      _validateRawJson();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Archivo "${file.name}" cargado en el editor.')),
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

  void _formatRawJson() {
    try {
      final decoded = jsonDecode(_rawJsonCtrl.text);
      const encoder = JsonEncoder.withIndent('  ');
      setState(() {
        _rawJsonCtrl.text = encoder.convert(decoded);
      });
      _validateRawJson();
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Corrige primero los errores de sintaxis JSON.'),
        ),
      );
    }
  }

  Future<void> _saveFromRawJson() async {
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona primero una temática.')),
      );
      return;
    }
    _validateRawJson();
    final parsed = _liveParseResult;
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

  void _previewGeneratedJson() {
    final topic = _buildTopicFromVisual();
    if (topic == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Completa al menos 1 tarjeta con Concepto y Definición para generar el JSON.',
          ),
        ),
      );
      return;
    }

    final pretty = topic.toPrettyPortableJson();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('JSON generado'),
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
                pretty,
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
              Clipboard.setData(ClipboardData(text: pretty));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('JSON copiado al portapapeles.')),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copiar JSON'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _rawJsonCtrl.text = pretty;
                _importTitleOverrideCtrl.text = topic.title;
              });
              _validateRawJson();
              Navigator.pop(ctx);
              _tabController.animateTo(0);
            },
            child: const Text('Abrir en código'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveFromVisualBuilder() async {
    final topic = _buildTopicFromVisual();
    if (topic == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Asegúrate de seleccionar una temática y completar Concepto y Definición en tus tarjetas.',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    await widget.store.saveCustomTopic(topic);
    setState(() {
      _rawJsonCtrl.text = topic.toPrettyPortableJson();
      _importTitleOverrideCtrl.text = topic.title;
    });
    _validateRawJson();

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

  @override
  Widget build(BuildContext context) {
    final categories = widget.store.categories;
    if (_selectedCategoryId == null && categories.isNotEmpty) {
      _selectedCategoryId = categories.first.id;
    }

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1020),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MEMORIX · EDITOR DE TEMARIOS',
                      style: TextStyle(
                        color: AppTheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Importa o crea tus JSON locales',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.textPrimary,
                        letterSpacing: -0.4,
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
                        _validateRawJson();
                      },
                    ),
                    const SizedBox(height: 12),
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
                        tabs: const [
                          Tab(
                            icon: Icon(Icons.upload_file_rounded, size: 18),
                            text: 'Importar / Código JSON',
                          ),
                          Tab(
                            icon: Icon(Icons.edit_note_rounded, size: 18),
                            text: 'Creador Visual de JSON',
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
                  children: [
                    _buildRawJsonTab(),
                    _buildVisualBuilderTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRawJsonTab() {
    final parse = _liveParseResult;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: _pickJsonFile,
              icon: const Icon(Icons.folder_open_rounded, size: 18),
              label: const Text('Cargar archivo .json'),
            ),
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _editingTopicId = null;
                  _importTitleOverrideCtrl.clear();
                  _rawJsonCtrl.text = MemorixRepository.sampleJsonTemplate();
                });
                _validateRawJson();
              },
              icon: const Icon(Icons.description_outlined, size: 18),
              label: const Text('Plantilla'),
            ),
            OutlinedButton.icon(
              onPressed: _formatRawJson,
              icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
              label: const Text('Formatear'),
            ),
            OutlinedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _rawJsonCtrl.text));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('JSON copiado al portapapeles.')),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copiar'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _importTitleOverrideCtrl,
          onChanged: (_) => _validateRawJson(),
          decoration: const InputDecoration(
            labelText: 'Título visible en la lista (opcional)',
            hintText: 'Si lo dejas vacío, se usa metadata.title del JSON',
          ),
        ),
        const SizedBox(height: 12),
        if (parse != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: parse.isValid
                  ? AppTheme.accentMint.withValues(alpha: 0.12)
                  : Colors.redAccent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: parse.isValid
                    ? AppTheme.accentMint.withValues(alpha: 0.4)
                    : Colors.redAccent.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  parse.isValid
                      ? Icons.check_circle_rounded
                      : Icons.warning_amber_rounded,
                  color: parse.isValid ? AppTheme.accentMint : Colors.redAccent,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    parse.isValid
                        ? 'JSON válido · "${parse.topic!.title}" (${parse.topic!.cards.length} tarjetas detectadas)'
                        : parse.error ?? 'JSON inválido',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        TextField(
          controller: _rawJsonCtrl,
          onChanged: (_) => _validateRawJson(),
          maxLines: 16,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 13,
            height: 1.4,
          ),
          decoration: const InputDecoration(
            labelText: 'Contenido JSON del temario',
            alignLabelWithHint: true,
            hintText: '{ "metadata": { ... }, "cards": [ ... ] }',
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _saveFromRawJson,
            icon: const Icon(Icons.save_rounded),
            label: const Text('Guardar temario JSON en Memorix'),
          ),
        ),
      ],
    );
  }

  Widget _buildVisualBuilderTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Metadatos del temario',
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
                          labelText: 'Curso (metadata.course)',
                          hintText: 'Ej: Java Avanzado',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _visualSectionCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Sección / slug',
                          hintText: 'Ej: concurrencia-java',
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
                    labelText: 'Descripción',
                    hintText: 'Resumen del contenido de las tarjetas',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Tarjetas (${_visualCards.length})',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            FilledButton.tonalIcon(
              onPressed: () {
                setState(() {
                  _visualCards.add(_EditableCardRow());
                });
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
                            horizontal: 8,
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
                        labelText: 'Concepto (concept)',
                        hintText: 'Término o pregunta clave',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: row.definitionCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Definición (definition)',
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
            OutlinedButton.icon(
              onPressed: _previewGeneratedJson,
              icon: const Icon(Icons.code_rounded, size: 18),
              label: const Text('Ver / Copiar JSON generado'),
            ),
            OutlinedButton.icon(
              onPressed: () {
                setState(() => _resetVisualBuilder());
              },
              icon: const Icon(Icons.cleaning_services_outlined, size: 18),
              label: const Text('Limpiar'),
            ),
            FilledButton.icon(
              onPressed: _saveFromVisualBuilder,
              icon: const Icon(Icons.save_rounded, size: 18),
              label: const Text('Guardar temario'),
            ),
          ],
        ),
      ],
    );
  }
}
