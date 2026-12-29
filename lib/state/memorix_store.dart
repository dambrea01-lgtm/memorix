/// Gestor de estado reactivo global de **Memorix** (`ChangeNotifier`).
library;

import 'package:flutter/foundation.dart';

import '../data/memorix_repository.dart';
import '../models/school_lesson.dart';
import '../models/study_category.dart';
import '../models/study_topic.dart';
import '../models/user_profile.dart';

/// Gestor de estado reactivo global de **Memorix** basado en [ChangeNotifier].
///
/// Centraliza la carga de temáticas, temarios JSON, clases animadas de Escuela
/// y el perfil del usuario, notificando automáticamente a la interfaz ante
/// cualquier creación, edición, borrado o puntuación obtenida.
class MemorixStore extends ChangeNotifier {
  /// Crea el store inyectando un [repository] personalizado o el predeterminado.
  MemorixStore({MemorixRepository? repository})
      : _repository = repository ?? MemorixRepository();

  final MemorixRepository _repository;

  List<StudyCategory> _categories = [];
  List<StudyCategory> _customCategories = [];
  List<StudyTopic> _customTopics = [];
  List<SchoolLesson> _schoolLessons = [];
  List<SchoolLesson> _customSchoolLessons = [];
  UserProfile _profile = const UserProfile();

  bool _isLoading = true;
  String? _errorMessage;

  String? _selectedCategoryId;
  String? _selectedTopicId;

  /// Lista inmutable de todas las temáticas cargadas (precargadas + personalizadas).
  List<StudyCategory> get categories => List.unmodifiable(_categories);

  /// Lista inmutable de todas las clases de la Escuela (precargadas + personalizadas).
  List<SchoolLesson> get schoolLessons => List.unmodifiable(_schoolLessons);

  /// Perfil actual del estudiante con puntos, nivel y estadísticas.
  UserProfile get profile => _profile;

  /// Indica si la app está cargando inicialmente los JSON locales.
  bool get isLoading => _isLoading;

  /// Mensaje de error de arranque si falló la carga inicial, o `null`.
  String? get errorMessage => _errorMessage;

  /// Suma total de temarios disponibles entre todas las temáticas.
  int get totalTopicsCount =>
      _categories.fold(0, (sum, cat) => sum + cat.topics.length);

  /// Suma total de tarjetas de estudio entre todas las temáticas.
  int get totalCardsCount =>
      _categories.fold(0, (sum, cat) => sum + cat.totalCards);

  /// Cantidad de temarios personalizados guardados por el usuario.
  int get customTopicsCount => _customTopics.length;

  /// Cantidad de clases de Escuela creadas por el usuario.
  int get customSchoolLessonsCount => _customSchoolLessons.length;

  /// Devuelve las clases de Escuela asociadas a una temática [categoryId].
  List<SchoolLesson> lessonsForCategory(String categoryId) {
    return _schoolLessons.where((l) => l.categoryId == categoryId).toList();
  }

  /// Temática actualmente seleccionada (por defecto la primera disponible).
  StudyCategory? get selectedCategory {
    if (_categories.isEmpty) return null;
    if (_selectedCategoryId != null) {
      for (final c in _categories) {
        if (c.id == _selectedCategoryId) return c;
      }
    }
    return _categories.first;
  }

  /// Temario actualmente seleccionado dentro de [selectedCategory].
  StudyTopic? get selectedTopic {
    final cat = selectedCategory;
    if (cat == null || cat.topics.isEmpty) return null;
    if (_selectedTopicId != null) {
      for (final t in cat.topics) {
        if (t.id == _selectedTopicId) return t;
      }
    }
    return cat.topics.first;
  }

  /// Busca una temática por su [id] o devuelve `null` si no existe.
  StudyCategory? categoryById(String id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Inicializa el estado cargando assets locales y datos guardados del usuario.
  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _customCategories = await _repository.loadCustomCategories();
      _customTopics = await _repository.loadCustomTopics();
      _customSchoolLessons = await _repository.loadCustomSchoolLessons();
      _categories = await _repository.loadAllCategories();
      _schoolLessons = await _repository.loadAllSchoolLessons();
      _profile = await _repository.loadUserProfile();

      if (_categories.isNotEmpty) {
        _selectedCategoryId = _categories.first.id;
        if (_categories.first.topics.isNotEmpty) {
          _selectedTopicId = _categories.first.topics.first.id;
        }
      }
    } catch (e) {
      _errorMessage = 'No se pudieron cargar los temarios locales: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Cambia la temática activa y selecciona automáticamente su primer temario.
  void selectCategory(String categoryId) {
    final cat = categoryById(categoryId);
    if (cat == null) return;
    _selectedCategoryId = cat.id;
    _selectedTopicId = cat.topics.isNotEmpty ? cat.topics.first.id : null;
    notifyListeners();
  }

  /// Fija explícitamente tanto la temática como el temario activos.
  void selectTopic(String categoryId, String topicId) {
    _selectedCategoryId = categoryId;
    _selectedTopicId = topicId;
    notifyListeners();
  }

  /// Crea y persiste localmente una nueva temática personalizada.
  Future<StudyCategory> createCategory({
    required String title,
    required String description,
    required String icon,
    required String colorHex,
  }) async {
    final slug = title
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final id =
        '${slug.isEmpty ? 'tematica' : slug}_${DateTime.now().millisecondsSinceEpoch}';

    final newCategory = StudyCategory(
      id: id,
      title: title.trim(),
      description: description.trim().isEmpty
          ? 'Temática personalizada creada en Memorix.'
          : description.trim(),
      icon: icon,
      colorHex: colorHex,
      topics: const [],
      isCustom: true,
    );

    _customCategories = [..._customCategories, newCategory];
    await _repository.saveCustomCategories(_customCategories);
    _categories = await _repository.loadAllCategories();
    _selectedCategoryId = newCategory.id;
    _selectedTopicId = null;
    notifyListeners();
    return newCategory;
  }

  /// Guarda o actualiza un temario JSON personalizado en almacenamiento local.
  Future<void> saveCustomTopic(StudyTopic topic) async {
    final customTopic = topic.copyWith(isCustom: true);
    final updated = List<StudyTopic>.from(_customTopics);
    final existingIndex = updated.indexWhere((t) => t.id == customTopic.id);
    if (existingIndex >= 0) {
      updated[existingIndex] = customTopic;
    } else {
      updated.add(customTopic);
    }

    _customTopics = updated;
    await _repository.saveCustomTopics(_customTopics);
    _categories = await _repository.loadAllCategories();
    _selectedCategoryId = customTopic.categoryId;
    _selectedTopicId = customTopic.id;
    notifyListeners();
  }

  /// Elimina un temario personalizado por su [topicId] y actualiza el estado.
  Future<void> deleteCustomTopic(String topicId) async {
    _customTopics = _customTopics.where((t) => t.id != topicId).toList();
    await _repository.saveCustomTopics(_customTopics);
    _categories = await _repository.loadAllCategories();
    if (_selectedTopicId == topicId) {
      final cat = selectedCategory;
      _selectedTopicId =
          (cat != null && cat.topics.isNotEmpty) ? cat.topics.first.id : null;
    }
    notifyListeners();
  }

  /// Guarda o actualiza una clase personalizada de la sección Escuela.
  Future<void> saveCustomSchoolLesson(SchoolLesson lesson) async {
    final customLesson = lesson.copyWith(isCustom: true);
    final updated = List<SchoolLesson>.from(_customSchoolLessons);
    final existingIndex = updated.indexWhere((l) => l.id == customLesson.id);
    if (existingIndex >= 0) {
      updated[existingIndex] = customLesson;
    } else {
      updated.add(customLesson);
    }

    _customSchoolLessons = updated;
    await _repository.saveCustomSchoolLessons(_customSchoolLessons);
    _schoolLessons = await _repository.loadAllSchoolLessons();
    notifyListeners();
  }

  /// Elimina una clase personalizada de la Escuela por su [lessonId].
  Future<void> deleteCustomSchoolLesson(String lessonId) async {
    _customSchoolLessons =
        _customSchoolLessons.where((l) => l.id != lessonId).toList();
    await _repository.saveCustomSchoolLessons(_customSchoolLessons);
    _schoolLessons = await _repository.loadAllSchoolLessons();
    notifyListeners();
  }

  /// Actualiza el nombre visible del usuario y lo guarda localmente.
  Future<void> updateUsername(String newName) async {
    final cleaned = newName.trim();
    if (cleaned.isEmpty) return;
    _profile = _profile.copyWith(username: cleaned);
    await _repository.saveUserProfile(_profile);
    notifyListeners();
  }

  /// Suma 1 tarjeta repasada y +1 punto de experiencia al voltear una flashcard.
  Future<void> recordFlashcardReviewed() async {
    _profile = _profile.copyWith(
      cardsReviewed: _profile.cardsReviewed + 1,
      totalPoints: _profile.totalPoints + 1,
    );
    await _repository.saveUserProfile(_profile);
    notifyListeners();
  }

  /// Marca una clase de Escuela como completada (+15 pts la primera vez, +5 pts al repetir).
  Future<void> recordSchoolLessonCompleted(String lessonId) async {
    final completedIds = List<String>.from(_profile.completedTopicIds);
    final isFirstTime = !completedIds.contains(lessonId);
    if (isFirstTime) {
      completedIds.add(lessonId);
    }
    _profile = _profile.copyWith(
      totalPoints: _profile.totalPoints + (isFirstTime ? 15 : 5),
      completedTopicIds: completedIds,
    );
    await _repository.saveUserProfile(_profile);
    notifyListeners();
  }

  /// Registra la finalización de una partida de minijuego y suma puntos al perfil.
  Future<void> recordGameSession({
    required String topicId,
    required int earnedPoints,
    required int correctMatches,
    bool completed = false,
  }) async {
    final safePoints = earnedPoints < 0 ? 0 : earnedPoints;
    final completedIds = List<String>.from(_profile.completedTopicIds);
    if (completed && !completedIds.contains(topicId)) {
      completedIds.add(topicId);
    }

    _profile = _profile.copyWith(
      totalPoints: _profile.totalPoints + safePoints,
      gamesPlayed: _profile.gamesPlayed + 1,
      correctMatches: _profile.correctMatches + correctMatches,
      completedTopicIds: completedIds,
    );
    await _repository.saveUserProfile(_profile);
    notifyListeners();
  }
}
