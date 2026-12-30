/// Capa de persistencia local, carga de assets JSON, cuentas cifradas y validación.
library;

import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/flashcard.dart';
import '../models/school_lesson.dart';
import '../models/study_category.dart';
import '../models/study_topic.dart';
import '../models/user_account.dart';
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

/// Paquete de datos inicial (Tutorial de bienvenida) asignado a cada perfil nuevo.
class AccountWorkspaceData {
  /// Agrupa las temáticas, clases de Escuela y perfil de estadísticas de un usuario.
  const AccountWorkspaceData({
    required this.categories,
    required this.schoolLessons,
    required this.profile,
  });

  /// Temáticas del usuario con sus temarios y tarjetas incrustadas.
  final List<StudyCategory> categories;

  /// Clases de la sección Escuela pertenecientes a la cuenta.
  final List<SchoolLesson> schoolLessons;

  /// Perfil de experiencia, nivel y estadísticas del usuario.
  final UserProfile profile;
}

/// Capa de acceso a datos local de **Memorix**.
///
/// Gestiona:
/// - El almacén JSON local de cuentas con contraseñas cifradas (`memorix_accounts_v1`).
/// - Espacios de trabajo 100% aislados por usuario en `SharedPreferences`.
/// - Generación del Tutorial de bienvenida al crear un perfil nuevo desde 0.
/// - Carga opcional del paquete de ejemplo (5 temáticas · 19 temarios · 19 clases).
class MemorixRepository {
  /// Ruta al paquete inicial completo asignado a cada usuario nuevo
  /// (Tutorial + Astronomía, Botánica, Informática y Cocina).
  static const String starterCurriculumAssetPath =
      'assets/data/starter_curriculum.json';

  /// Ruta al índice maestro del paquete de ejemplo incluido en assets.
  static const String catalogAssetPath = 'assets/data/catalog.json';

  /// Ruta al archivo JSON con las 19 clases de ejemplo del profesor.
  static const String schoolLessonsAssetPath = 'assets/data/school_lessons.json';

  static const String _accountsKey = 'memorix_accounts_v1';
  static const String _activeAccountIdKey = 'memorix_active_account_id_v1';

  String _categoriesKey(String accountId) => 'memorix_user_${accountId}_categories_v2';
  String _topicsKey(String accountId) => 'memorix_user_${accountId}_topics_v2';
  String _lessonsKey(String accountId) => 'memorix_user_${accountId}_lessons_v2';
  String _profileKey(String accountId) => 'memorix_user_${accountId}_profile_v2';

  // ==================== CUENTAS CIFRADAS EN JSON LOCAL ====================

  /// Recupera todas las cuentas locales registradas con sus claves cifradas.
  Future<List<UserAccount>> loadAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_accountsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(UserAccount.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Guarda la lista de cuentas locales en formato JSON cifrado.
  Future<void> saveAccounts(List<UserAccount> accounts) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(accounts.map((a) => a.toJson()).toList());
    await prefs.setString(_accountsKey, encoded);
  }

  /// Devuelve el JSON local de cuentas formateado (para verificar que está cifrado).
  Future<String> loadRawAccountsPrettyJson() async {
    final accounts = await loadAccounts();
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert({
      'version': '0.2.0',
      'encryption': 'MEMORIX-SHA256-CTR-HMAC-V2',
      'accounts': accounts.map((a) => a.toJson()).toList(),
    });
  }

  /// Lee el identificador de la última cuenta con sesión abierta, si existe.
  Future<String?> loadActiveAccountId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_activeAccountIdKey);
  }

  /// Persiste o limpia (`null`) la sesión activa local.
  Future<void> saveActiveAccountId(String? accountId) async {
    final prefs = await SharedPreferences.getInstance();
    if (accountId == null) {
      await prefs.remove(_activeAccountIdKey);
    } else {
      await prefs.setString(_activeAccountIdKey, accountId);
    }
  }

  // ==================== ESPACIO DE TRABAJO POR USUARIO ====================

  /// Carga el currículum inicial completo desde `starter_curriculum.json`
  /// (Tutorial + Astronomía, Botánica, Informática y Cocina: 13 temas, 246 tarjetas
  /// y 13 clases de 8 diálogos) para todo usuario recién creado.
  Future<AccountWorkspaceData> loadNewUserStarterWorkspace({
    required String username,
  }) async {
    try {
      final raw = await rootBundle.loadString(starterCurriculumAssetPath);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final rawCats = decoded['categories'] as List<dynamic>? ?? [];
      final rawLessons = decoded['lessons'] as List<dynamic>? ?? [];

      final categories = <StudyCategory>[];
      for (final item in rawCats.whereType<Map<String, dynamic>>()) {
        final rawTopics = item['topics'] as List<dynamic>? ?? [];
        final topics = rawTopics
            .whereType<Map<String, dynamic>>()
            .map((t) => StudyTopic.fromStorageJson(t).copyWith(isCustom: true))
            .toList();
        categories.add(
          StudyCategory.fromStorageJson(item, topics: topics)
              .copyWith(isCustom: true),
        );
      }

      final lessons = rawLessons
          .whereType<Map<String, dynamic>>()
          .map((l) {
            final parsed = SchoolLesson.fromStorageJson(l).copyWith(isCustom: true);
            if (parsed.id == 'school_tutorial_welcome') {
              return parsed.copyWith(
                title: '01. ¡Bienvenido a Memorix, $username!',
              );
            }
            return parsed;
          })
          .toList();

      if (categories.isNotEmpty) {
        return AccountWorkspaceData(
          categories: categories,
          schoolLessons: lessons,
          profile: UserProfile(username: username),
        );
      }
    } catch (_) {
      // Si fallase la lectura del asset, caemos al Tutorial embebido en memoria.
    }
    return buildWelcomeTutorialSeed(username: username);
  }

  /// Construye el espacio inicial mínimo de respaldo (Tutorial de bienvenida).
  AccountWorkspaceData buildWelcomeTutorialSeed({required String username}) {
    const tutorialCategoryId = 'tutorial_bienvenida';
    const tutorialTopicId = 'tutorial_memorix_01';

    final welcomeTopic = StudyTopic(
      id: tutorialTopicId,
      categoryId: tutorialCategoryId,
      title: '01. Tutorial de Memorix',
      metadata: const TopicMetadata(
        course: 'Tutorial',
        section: 'primeros-pasos',
        title: '01. Tutorial de Memorix',
        description:
            'Aprende en 6 tarjetas cómo crear temarios, estudiar, jugar y usar la Escuela.',
      ),
      isCustom: true,
      cards: const [
        Flashcard(
          id: '1',
          concept: '¿Cómo funciona Memorix?',
          definition:
              'Organizas tu estudio en Temáticas → Temarios → Tarjetas (Concepto y Definición). Todo se guarda en tu perfil local.',
        ),
        Flashcard(
          id: '2',
          concept: 'Crear tarjetas sin JSON (y con JSON)',
          definition:
              'En la pestaña Crear puedes escribir tus tarjetas visualmente paso a paso o cambiar a Modo JSON para importar/exportar archivos .json.',
        ),
        Flashcard(
          id: '3',
          concept: 'Gestionar y editar tarjetas',
          definition:
              'Dentro de cada temario pulsa "Gestionar tarjetas" para revisar todas tus tarjetas, editar textos, añadir nuevas o borrar las que no necesites.',
        ),
        Flashcard(
          id: '4',
          concept: 'Zona de Juegos (4 minijuegos)',
          definition:
              'Tus tarjetas alimentan automáticamente 4 juegos: Conectar Conceptos, Cartas Boca Abajo, Quiz Contrarreloj y Verdadero o Falso Express.',
        ),
        Flashcard(
          id: '5',
          concept: 'Sección Escuela con el Profesor Memo',
          definition:
              'Crea clases explicativas con diálogos paso a paso y elige entre 50 animaciones de Flutter Flame (incluidas 5 junto a Memi) para que el profesor te explique cada tema.',
        ),
        Flashcard(
          id: '6',
          concept: 'Cuentas cifradas en local',
          definition:
              'Tu contraseña se guarda cifrada automáticamente en el JSON local para que nadie pueda leerla y proteger tu sesión y el borrado de cuenta.',
        ),
      ],
    );

    final welcomeCategory = StudyCategory(
      id: tutorialCategoryId,
      title: 'Tutorial de Bienvenida',
      description:
          'Guía rápida para estrenar tu cuenta en Memorix. Puedes editarla o eliminarla cuando quieras.',
      icon: 'star',
      colorHex: '#6C63FF',
      topics: [welcomeTopic],
      isCustom: true,
    );

    final welcomeLesson = SchoolLesson(
      id: 'school_tutorial_welcome',
      categoryId: tutorialCategoryId,
      topicId: tutorialTopicId,
      title: '01. ¡Bienvenido a Memorix, $username!',
      description:
          'El Profesor Memo y Memi te enseñan en 1 minuto cómo sacarle partido a tu cuenta.',
      professorName: 'Profesor Memo',
      isCustom: true,
      dialogues: [
        ProfessorDialogue(
          id: '1',
          animation: ProfessorAnimation.withMemiWave,
          boardTitle: '¡HOLA, $username!',
          text:
              '¡Bienvenido a tu nueva cuenta en Memorix! Empiezas con un espacio limpio desde cero junto a Memi aquí en el aula y este temario Tutorial.',
        ),
        const ProfessorDialogue(
          id: '2',
          animation: ProfessorAnimation.withMemiExplain,
          boardTitle: 'TARJETAS → JUEGOS',
          text:
              'Cada temario que crees en la pestaña Crear (visualmente o con JSON) alimenta automáticamente las Flashcards 3D y los 4 minijuegos.',
        ),
        const ProfessorDialogue(
          id: '3',
          animation: ProfessorAnimation.withMemiMagic,
          boardTitle: '50 ANIMACIONES FLAME',
          text:
              'También puedes editar esta misma clase o crear tus propias lecciones de Escuela eligiendo cualquiera de mis 50 animaciones (¡5 junto a Memi!).',
        ),
        const ProfessorDialogue(
          id: '4',
          animation: ProfessorAnimation.withMemiAlert,
          boardTitle: 'SIN TARJETAS = SIN JUEGOS',
          text:
              'Recuerda: si borras todos tus temarios con tarjetas, los minijuegos se bloquearán hasta que vuelvas a crear al menos un temario.',
        ),
        const ProfessorDialogue(
          id: '5',
          animation: ProfessorAnimation.withMemiCelebrate,
          boardTitle: '¡LISTO PARA DESPEGAR!',
          text:
              '¡Todo tuyo! Repasa las 6 tarjetas del Tutorial o ve directo a Crear para montar tu primera asignatura real.',
        ),
      ],
    );

    return AccountWorkspaceData(
      categories: [welcomeCategory],
      schoolLessons: [welcomeLesson],
      profile: UserProfile(username: username),
    );
  }

  /// Carga todo el espacio aislado de un usuario concreto [accountId].
  Future<AccountWorkspaceData> loadAccountWorkspace(
    UserAccount account,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final rawCats = prefs.getString(_categoriesKey(account.id));
    final rawTopics = prefs.getString(_topicsKey(account.id));
    final rawLessons = prefs.getString(_lessonsKey(account.id));
    final rawProfile = prefs.getString(_profileKey(account.id));

    // Si es la primera vez que se accede y no hay datos inicializados, sembramos el currículum inicial.
    if (rawCats == null && rawTopics == null && rawLessons == null) {
      final seed = await loadNewUserStarterWorkspace(username: account.username);
      await saveAccountWorkspace(account.id, seed);
      return seed;
    }

    final categoriesBase = <StudyCategory>[];
    if (rawCats != null && rawCats.isNotEmpty) {
      try {
        final list = jsonDecode(rawCats) as List<dynamic>;
        for (final item in list.whereType<Map<String, dynamic>>()) {
          categoriesBase.add(StudyCategory.fromStorageJson(item));
        }
      } catch (_) {}
    }

    final topics = <StudyTopic>[];
    if (rawTopics != null && rawTopics.isNotEmpty) {
      try {
        final list = jsonDecode(rawTopics) as List<dynamic>;
        for (final item in list.whereType<Map<String, dynamic>>()) {
          topics.add(StudyTopic.fromStorageJson(item));
        }
      } catch (_) {}
    }

    // Asociamos cada temario con su temática correspondiente.
    final hydratedCategories = categoriesBase.map((cat) {
      final catTopics = topics.where((t) => t.categoryId == cat.id).toList();
      return cat.copyWith(topics: catTopics);
    }).toList();

    final lessons = <SchoolLesson>[];
    if (rawLessons != null && rawLessons.isNotEmpty) {
      try {
        final list = jsonDecode(rawLessons) as List<dynamic>;
        for (final item in list.whereType<Map<String, dynamic>>()) {
          lessons.add(SchoolLesson.fromStorageJson(item));
        }
      } catch (_) {}
    }

    UserProfile profile = UserProfile(username: account.username);
    if (rawProfile != null && rawProfile.isNotEmpty) {
      try {
        profile = UserProfile.fromJson(
          jsonDecode(rawProfile) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    return AccountWorkspaceData(
      categories: hydratedCategories,
      schoolLessons: lessons,
      profile: profile,
    );
  }

  /// Guarda el estado completo del espacio de trabajo de [accountId].
  Future<void> saveAccountWorkspace(
    String accountId,
    AccountWorkspaceData data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final allTopics = data.categories.expand((c) => c.topics).toList();

    await prefs.setString(
      _categoriesKey(accountId),
      jsonEncode(data.categories.map((c) => c.toStorageJson()).toList()),
    );
    await prefs.setString(
      _topicsKey(accountId),
      jsonEncode(allTopics.map((t) => t.toStorageJson()).toList()),
    );
    await prefs.setString(
      _lessonsKey(accountId),
      jsonEncode(data.schoolLessons.map((l) => l.toStorageJson()).toList()),
    );
    await prefs.setString(
      _profileKey(accountId),
      jsonEncode(data.profile.toJson()),
    );
  }

  /// Borra permanentemente todos los datos locales asociados a [accountId].
  Future<void> deleteAccountWorkspace(String accountId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_categoriesKey(accountId));
    await prefs.remove(_topicsKey(accountId));
    await prefs.remove(_lessonsKey(accountId));
    await prefs.remove(_profileKey(accountId));
  }

  // ==================== PAQUETE DE EJEMPLO OPCIONAL (ASSETS) ====================

  /// Carga opcionalmente las 5 temáticas y 19 clases de ejemplo desde `assets/data/`.
  Future<({List<StudyCategory> categories, List<SchoolLesson> lessons})>
      loadBundledSamplePack() async {
    final categories = await _loadBundledCategories();
    final lessons = await _loadBundledSchoolLessons();
    return (categories: categories, lessons: lessons);
  }

  /// Lee y decodifica las lecciones escolares incluidas en el paquete de assets.
  Future<List<SchoolLesson>> _loadBundledSchoolLessons() async {
    try {
      final raw = await rootBundle.loadString(schoolLessonsAssetPath);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = decoded['lessons'] as List<dynamic>? ?? [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(
            (item) => SchoolLesson.fromStorageJson(item).copyWith(isCustom: true),
          )
          .where((lesson) => lesson.dialogues.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Lee el catálogo maestro de ejemplo y carga cada archivo JSON de tarjetas.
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
            isCustom: true,
          );
          if (parsed.isValid && parsed.topic != null) {
            topics.add(parsed.topic!);
          }
        } catch (_) {}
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
          isCustom: true,
        ),
      );
    }

    return categories;
  }

  // ==================== PARSERS Y PLANTILLAS JSON ====================

  /// Valida y analiza el formato JSON portable de un temario de tarjetas.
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
          error:
              'La tarjeta #${i + 1} ("${card.concept}") no tiene el campo "definition".',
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

    final effectiveTitle =
        (titleOverride != null && titleOverride.trim().isNotEmpty)
            ? titleOverride.trim()
            : (metadata.title.isNotEmpty ? metadata.title : 'Nuevo temario');

    final slug = _slugify(
      customId ??
          (metadata.section.isNotEmpty ? metadata.section : effectiveTitle),
    );
    final effectiveId =
        customId ?? '${slug}_${DateTime.now().millisecondsSinceEpoch}';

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

  /// Valida y analiza el formato JSON portable de una clase de Escuela.
  static SchoolLessonParseResult parsePortableSchoolLessonJson(
    String rawJson, {
    required String categoryId,
    String? customId,
    String? titleOverride,
    bool isCustom = true,
  }) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      return const SchoolLessonParseResult(
        error: 'El contenido JSON está vacío.',
      );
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
        error:
            'La raíz del JSON debe ser un objeto con "metadata" y "dialogues".',
      );
    }

    final rawDialogues = decoded['dialogues'];
    if (rawDialogues is! List || rawDialogues.isEmpty) {
      return const SchoolLessonParseResult(
        error:
            'El JSON debe incluir un array "dialogues" con al menos 1 diálogo.',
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
    final professorName =
        (meta['professorName'] ?? 'Profesor Memo').toString().trim();
    final topicId = meta['topicId']?.toString().trim();

    final slug = _slugify(customId ?? effectiveTitle);
    final effectiveId =
        customId ?? 'school_${slug}_${DateTime.now().millisecondsSinceEpoch}';

    return SchoolLessonParseResult(
      lesson: SchoolLesson(
        id: effectiveId,
        categoryId: categoryId,
        topicId: (topicId != null && topicId.isNotEmpty) ? topicId : null,
        title: effectiveTitle,
        description: description,
        professorName: professorName.isEmpty ? 'Profesor Memo' : professorName,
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
        'description': 'Explicación paso a paso con el Profesor Memo.',
        'professorName': 'Profesor Memo',
      },
      'dialogues': [
        {
          'id': 1,
          'animation': 'greeting',
          'boardTitle': 'BIENVENIDOS',
          'text':
              '¡Hola clase! Hoy vamos a aprender este tema con calma y buen humor.',
        },
        {
          'id': 2,
          'animation': 'explaining',
          'boardTitle': 'CONCEPTO CLAVE',
          'text':
              'Lo más importante que debes recordar es conectar la teoría con ejemplos reales.',
        },
        {
          'id': 3,
          'animation': 'eureka',
          'boardTitle': '¡TRUCO PRO!',
          'text':
              '¡Eureka! Si puedes explicárselo a un amigo en 30 segundos, ya lo dominas.',
        },
        {
          'id': 4,
          'animation': 'celebrating',
          'boardTitle': '¡A PRACTICAR!',
          'text':
              '¡Bravo! Ahora pasa a las tarjetas o a los minijuegos para fijar lo aprendido.',
        },
      ],
    };
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(sample);
  }
}
