/// Capa de persistencia local, carga de assets JSON y validación de esquemas.
library;

import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/flashcard.dart';
import '../models/school_lesson.dart';
import '../models/study_category.dart';
import '../models/study_topic.dart';
import '../models/user_profile.dart';

/// Resultado estructurado de analizar y validar un JSON de temario de tarjetas.
class TopicParseResult {
  /// Crea un resultado con [topic] si fue válido o con [error] explicativo.
  const TopicParseResult({this.topic, this.error});

  /// Temario listo para usar cuando la validación es exitosa.
  final StudyTopic? topic;

  /// Mensaje descriptivo en español si ocurrió un error de formato o esquema.
  final String? error;

  /// Indica si el JSON superó todas las validaciones.
  bool get isValid => topic != null && error == null;
}

/// Resultado estructurado de analizar y validar un JSON de clase de Escuela.
class SchoolLessonParseResult {
  /// Crea un resultado con [lesson] si fue válido o con [error] explicativo.
  const SchoolLessonParseResult({this.lesson, this.error});

  /// Lección escolar lista para usar en el aula Flame.
  final SchoolLesson? lesson;

  /// Mensaje de error en español si el JSON no cumple el esquema esperado.
  final String? error;

  /// Indica si el JSON de la lección es válido.
  bool get isValid => lesson != null && error == null;
}

/// Capa de acceso a datos local de **Memorix**.
///
/// Combina los archivos JSON precargados en `assets/data/` con los datos
/// personalizados creados por el usuario y persistidos en `SharedPreferences`
/// (compatible con Android, iOS, Web, Windows, macOS y Linux).
class MemorixRepository {
  /// Ruta al índice maestro de temáticas y temarios precargados.
  static const String catalogAssetPath = 'assets/data/catalog.json';

  /// Ruta al archivo JSON con las clases iniciales del profesor.
  static const String schoolLessonsAssetPath = 'assets/data/school_lessons.json';
  static const String _customCategoriesKey = 'memorix_custom_categories_v1';
  static const String _customTopicsKey = 'memorix_custom_topics_v1';
  static const String _customSchoolLessonsKey = 'memorix_custom_school_lessons_v1';
  static const String _userProfileKey = 'memorix_user_profile_v1';

  /// Carga las temáticas precargadas en `assets/data/catalog.json` y fusiona
  /// encima las temáticas y temarios creados o editados por el usuario.
  Future<List<StudyCategory>> loadAllCategories() async {
    final bundledCategories = await _loadBundledCategories();
    final customCategories = await loadCustomCategories();
    final customTopics = await loadCustomTopics();

    final categoryMap = <String, StudyCategory>{};
    for (final cat in bundledCategories) {
      categoryMap[cat.id] = cat;
    }
    for (final cat in customCategories) {
      if (!categoryMap.containsKey(cat.id)) {
        categoryMap[cat.id] = cat;
      }
    }

    // Merge custom topics into their respective categories.
    for (final customTopic in customTopics) {
      final targetCat = categoryMap[customTopic.categoryId];
      if (targetCat == null) continue;

      final updatedTopics = List<StudyTopic>.from(targetCat.topics);
      final existingIdx = updatedTopics.indexWhere((t) => t.id == customTopic.id);
      if (existingIdx >= 0) {
        updatedTopics[existingIdx] = customTopic;
      } else {
        updatedTopics.add(customTopic);
      }
      categoryMap[customTopic.categoryId] = targetCat.copyWith(topics: updatedTopics);
    }

    return categoryMap.values.toList();
  }

  /// Carga las clases precargadas de `school_lessons.json` y fusiona las del usuario.
  Future<List<SchoolLesson>> loadAllSchoolLessons() async {
    final bundled = await _loadBundledSchoolLessons();
    final custom = await loadCustomSchoolLessons();

    final lessonMap = <String, SchoolLesson>{};
    for (final l in bundled) {
      lessonMap[l.id] = l;
    }
    for (final l in custom) {
      lessonMap[l.id] = l;
    }
    return lessonMap.values.toList();
  }

  /// Lee y decodifica las lecciones escolares incluidas en el paquete de assets.
  Future<List<SchoolLesson>> _loadBundledSchoolLessons() async {
    try {
      final raw = await rootBundle.loadString(schoolLessonsAssetPath);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = decoded['lessons'] as List<dynamic>? ?? [];
      return list
          .whereType<Map<String, dynamic>>()
          .map((item) => SchoolLesson.fromStorageJson(item).copyWith(isCustom: false))
          .where((lesson) => lesson.dialogues.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Lee el catálogo maestro y carga cada archivo JSON de tarjetas vinculado.
  Future<List<StudyCategory>> _loadBundledCategories() async {
    final catalogRaw = await rootBundle.loadString(catalogAssetPath);
    final catalogJson = jsonDecode(catalogRaw) as Map<String, dynamic>;
    final rawCategories = catalogJson['categories'] as List<dynamic>? ?? [];

    final categories = <StudyCategory>[];
    for (final item in rawCategories) {
      if (item is! Map<String, dynamic>) continue;
      final catId = (item['id'] ?? '').toString();
      final rawTopics = item['topics'] as List<dynamic>? ?? [];

      final topics = <StudyTopic>[];
      for (final topicEntry in rawTopics) {
        if (topicEntry is! Map<String, dynamic>) continue;
        final assetPath = (topicEntry['assetPath'] ?? '').toString();
        final topicId = (topicEntry['id'] ?? '').toString();
        final catalogTitle = (topicEntry['title'] ?? 'Sin título').toString();

        try {
          final deckRaw = await rootBundle.loadString(assetPath);
          final parsed = parsePortableTopicJson(
            deckRaw,
            categoryId: catId,
            customId: topicId,
            titleOverride: catalogTitle,
            assetPath: assetPath,
            isCustom: false,
          );
          if (parsed.isValid && parsed.topic != null) {
            topics.add(parsed.topic!);
          }
        } catch (_) {
          // Skip malformed bundled files without crashing app startup.
        }
      }

      categories.add(
        StudyCategory(
          id: catId,
          title: (item['title'] ?? 'Temática').toString(),
          description: (item['description'] ?? '').toString(),
          icon: (item['icon'] ?? 'book').toString(),
          colorHex: (item['colorHex'] ?? '#6C63FF').toString(),
          requiredPoints: (item['requiredPoints'] as num?)?.toInt() ?? 0,
          topics: topics,
          isCustom: false,
        ),
      );
    }

    return categories;
  }

  /// Validates and parses Memorix Topic JSON format:
  /// { "metadata": { ... }, "cards": [ { "id": 1, "concept": "...", "definition": "..." } ] }
  static TopicParseResult parsePortableTopicJson(
    String rawJson, {
    required String categoryId,
    String? customId,
    String? titleOverride,
    String? assetPath,
    bool isCustom = true,
  }) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      return const TopicParseResult(error: 'El contenido JSON está vacío.');
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException catch (e) {
      return TopicParseResult(
        error: 'JSON inválido (error de sintaxis): ${e.message}',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      return const TopicParseResult(
        error: 'La raíz del JSON debe ser un objeto con "metadata" y "cards".',
      );
    }

    final rawCards = decoded['cards'];
    if (rawCards is! List || rawCards.isEmpty) {
      return const TopicParseResult(
        error: 'El JSON debe incluir un array "cards" con al menos 1 tarjeta.',
      );
    }

    final cards = <Flashcard>[];
    final seenIds = <String>{};
    for (var i = 0; i < rawCards.length; i++) {
      final entry = rawCards[i];
      if (entry is! Map<String, dynamic>) {
        return TopicParseResult(
          error: 'La tarjeta #${i + 1} no tiene un formato de objeto válido.',
        );
      }

      final card = Flashcard.fromJson(entry, fallbackIndex: i);
      if (card.concept.isEmpty) {
        return TopicParseResult(
          error: 'La tarjeta #${i + 1} no tiene el campo "concept".',
        );
      }
      if (card.definition.isEmpty) {
        return TopicParseResult(
          error: 'La tarjeta #${i + 1} ("${card.concept}") no tiene el campo "definition".',
        );
      }

      var uniqueId = card.id;
      if (seenIds.contains(uniqueId)) {
        uniqueId = '${card.id}_${i + 1}';
      }
      seenIds.add(uniqueId);
      cards.add(card.copyWith(id: uniqueId));
    }

    final rawMetadata = decoded['metadata'] is Map<String, dynamic>
        ? decoded['metadata'] as Map<String, dynamic>
        : null;
    final metadata = TopicMetadata.fromJson(
      rawMetadata,
      fallbackTitle: titleOverride ?? 'Nuevo temario',
    );

    final effectiveTitle = (titleOverride != null && titleOverride.trim().isNotEmpty)
        ? titleOverride.trim()
        : (metadata.title.isNotEmpty ? metadata.title : 'Nuevo temario');

    final slug = _slugify(
      customId ??
          (metadata.section.isNotEmpty ? metadata.section : effectiveTitle),
    );
    final effectiveId = customId ?? '${slug}_${DateTime.now().millisecondsSinceEpoch}';

    return TopicParseResult(
      topic: StudyTopic(
        id: effectiveId,
        categoryId: categoryId,
        title: effectiveTitle,
        metadata: metadata,
        cards: cards,
        assetPath: assetPath,
        isCustom: isCustom,
      ),
    );
  }

  /// Validates and parses Memorix School Lesson JSON format:
  /// { "metadata": { "title": "...", "description": "...", "professorName": "..." },
  ///   "dialogues": [ { "id": 1, "animation": "greeting", "boardTitle": "...", "text": "..." } ] }
  static SchoolLessonParseResult parsePortableSchoolLessonJson(
    String rawJson, {
    required String categoryId,
    String? customId,
    String? titleOverride,
    bool isCustom = true,
  }) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      return const SchoolLessonParseResult(error: 'El contenido JSON está vacío.');
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException catch (e) {
      return SchoolLessonParseResult(
        error: 'JSON inválido (error de sintaxis): ${e.message}',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      return const SchoolLessonParseResult(
        error: 'La raíz del JSON debe ser un objeto con "metadata" y "dialogues".',
      );
    }

    final rawDialogues = decoded['dialogues'];
    if (rawDialogues is! List || rawDialogues.isEmpty) {
      return const SchoolLessonParseResult(
        error: 'El JSON debe incluir un array "dialogues" con al menos 1 diálogo.',
      );
    }

    final dialogues = <ProfessorDialogue>[];
    final seenIds = <String>{};
    for (var i = 0; i < rawDialogues.length; i++) {
      final entry = rawDialogues[i];
      if (entry is! Map<String, dynamic>) {
        return SchoolLessonParseResult(
          error: 'El diálogo #${i + 1} no es un objeto válido.',
        );
      }

      final dlg = ProfessorDialogue.fromJson(entry, fallbackIndex: i);
      if (dlg.text.isEmpty) {
        return SchoolLessonParseResult(
          error: 'El diálogo #${i + 1} no tiene el campo "text".',
        );
      }

      var uniqueId = dlg.id;
      if (seenIds.contains(uniqueId)) {
        uniqueId = '${dlg.id}_${i + 1}';
      }
      seenIds.add(uniqueId);
      dialogues.add(dlg.copyWith(id: uniqueId));
    }

    final meta = decoded['metadata'] is Map<String, dynamic>
        ? decoded['metadata'] as Map<String, dynamic>
        : <String, dynamic>{};

    final metaTitle = (meta['title'] ?? '').toString().trim();
    final effectiveTitle =
        (titleOverride != null && titleOverride.trim().isNotEmpty)
            ? titleOverride.trim()
            : (metaTitle.isNotEmpty ? metaTitle : 'Nueva clase del profesor');

    final description = (meta['description'] ?? '').toString().trim();
    final professorName = (meta['professorName'] ?? 'Prof. Memo').toString().trim();
    final topicId = meta['topicId']?.toString().trim();

    final slug = _slugify(customId ?? effectiveTitle);
    final effectiveId = customId ?? 'school_${slug}_${DateTime.now().millisecondsSinceEpoch}';

    return SchoolLessonParseResult(
      lesson: SchoolLesson(
        id: effectiveId,
        categoryId: categoryId,
        topicId: (topicId != null && topicId.isNotEmpty) ? topicId : null,
        title: effectiveTitle,
        description: description,
        professorName: professorName.isEmpty ? 'Prof. Memo' : professorName,
        dialogues: dialogues,
        isCustom: isCustom,
      ),
    );
  }

  /// Convierte cualquier título en un identificador slug seguro en minúsculas.
  static String _slugify(String input) {
    final lower = input.toLowerCase().trim();
    final replaced = lower.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final trimmed = replaced.replaceAll(RegExp(r'^-+|-+$'), '');
    return trimmed.isEmpty ? 'temario' : trimmed;
  }

  /// Devuelve una plantilla JSON de ejemplo válida para crear temarios de tarjetas.
  static String sampleJsonTemplate() {
    const sample = {
      'metadata': {
        'course': 'Mi Curso',
        'section': 'fundamentos-ejemplo',
        'title': '01. Conceptos Fundamentales',
        'description': 'Plantilla de ejemplo compatible con Memorix.',
      },
      'cards': [
        {
          'id': 1,
          'concept': 'Repetición espaciada',
          'definition':
              'Técnica de estudio que consiste en repasar conceptos en intervalos crecientes de tiempo para consolidar la memoria a largo plazo.',
        },
        {
          'id': 2,
          'concept': 'Active Recall',
          'definition':
              'Estrategia de aprendizaje basada en recuperar activamente información de la memoria en lugar de releer pasivamente.',
        },
        {
          'id': 3,
          'concept': 'JSON',
          'definition':
              'JavaScript Object Notation: formato ligero de intercambio de datos fácil de leer y editar por humanos y máquinas.',
        },
      ],
    };
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(sample);
  }

  /// Devuelve una plantilla JSON de ejemplo válida para crear clases de Escuela.
  static String sampleSchoolLessonJsonTemplate() {
    const sample = {
      'metadata': {
        'title': 'Mi primera clase animada',
        'description': 'Explicación paso a paso con el Prof. Memo.',
        'professorName': 'Prof. Memo',
      },
      'dialogues': [
        {
          'id': 1,
          'animation': 'greeting',
          'boardTitle': 'BIENVENIDOS',
          'text': '¡Hola clase! Hoy vamos a aprender este tema con calma y buen humor.',
        },
        {
          'id': 2,
          'animation': 'explaining',
          'boardTitle': 'CONCEPTO CLAVE',
          'text': 'Lo más importante que debes recordar es conectar la teoría con ejemplos reales.',
        },
        {
          'id': 3,
          'animation': 'eureka',
          'boardTitle': '¡TRUCO PRO!',
          'text': '¡Eureka! Si puedes explicárselo a un amigo en 30 segundos, ya lo dominas.',
        },
        {
          'id': 4,
          'animation': 'celebrating',
          'boardTitle': '¡A PRACTICAR!',
          'text': '¡Bravo! Ahora pasa a las tarjetas o a los minijuegos para fijar lo aprendido.',
        },
      ],
    };
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(sample);
  }

  /// Recupera las temáticas personalizadas guardadas en `SharedPreferences`.
  Future<List<StudyCategory>> loadCustomCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_customCategoriesKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map((e) => StudyCategory.fromStorageJson(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Persiste la lista de temáticas personalizadas del usuario.
  Future<void> saveCustomCategories(List<StudyCategory> categories) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(categories.map((c) => c.toStorageJson()).toList());
    await prefs.setString(_customCategoriesKey, encoded);
  }

  /// Recupera los temarios JSON personalizados guardados localmente.
  Future<List<StudyTopic>> loadCustomTopics() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_customTopicsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map((e) => StudyTopic.fromStorageJson(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Persiste los temarios JSON personalizados del usuario.
  Future<void> saveCustomTopics(List<StudyTopic> topics) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(topics.map((t) => t.toStorageJson()).toList());
    await prefs.setString(_customTopicsKey, encoded);
  }

  /// Recupera las clases de Escuela personalizadas guardadas localmente.
  Future<List<SchoolLesson>> loadCustomSchoolLessons() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_customSchoolLessonsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map((e) => SchoolLesson.fromStorageJson(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Persiste las clases de Escuela personalizadas del usuario.
  Future<void> saveCustomSchoolLessons(List<SchoolLesson> lessons) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(lessons.map((l) => l.toStorageJson()).toList());
    await prefs.setString(_customSchoolLessonsKey, encoded);
  }

  /// Carga el perfil del estudiante o devuelve un perfil inicial nuevo.
  Future<UserProfile> loadUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userProfileKey);
    if (raw == null || raw.isEmpty) return const UserProfile();
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return UserProfile.fromJson(decoded);
    } catch (_) {
      return const UserProfile();
    }
  }

  /// Guarda el perfil actualizado del usuario en `SharedPreferences`.
  Future<void> saveUserProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userProfileKey, jsonEncode(profile.toJson()));
  }
}
