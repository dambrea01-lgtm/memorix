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

  List<StudyCategory> get categories => List.unmodifiable(_categories);
  List<SchoolLesson> get schoolLessons => List.unmodifiable(_schoolLessons);
  UserProfile get profile => _profile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalTopicsCount =>
      _categories.fold(0, (sum, cat) => sum + cat.topics.length);

  int get totalCardsCount =>
      _categories.fold(0, (sum, cat) => sum + cat.totalCards);

  int get customTopicsCount => _customTopics.length;
  int get customSchoolLessonsCount => _customSchoolLessons.length;

  List<SchoolLesson> lessonsForCategory(String categoryId) {
    return _schoolLessons.where((l) => l.categoryId == categoryId).toList();
  }

  StudyCategory? get selectedCategory {
    if (_categories.isEmpty) return null;
    if (_selectedCategoryId != null) {
      for (final c in _categories) {
        if (c.id == _selectedCategoryId) return c;
      }
    }
    return _categories.first;
  }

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

  void selectCategory(String categoryId) {
    final cat = categoryById(categoryId);
    if (cat == null) return;
    _selectedCategoryId = cat.id;
    _selectedTopicId = cat.topics.isNotEmpty ? cat.topics.first.id : null;
    notifyListeners();
  }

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

  Future<void> deleteCustomSchoolLesson(String lessonId) async {
    _customSchoolLessons =
        _customSchoolLessons.where((l) => l.id != lessonId).toList();
    await _repository.saveCustomSchoolLessons(_customSchoolLessons);
    _schoolLessons = await _repository.loadAllSchoolLessons();
    notifyListeners();
  }

  Future<void> updateUsername(String newName) async {
    final cleaned = newName.trim();
    if (cleaned.isEmpty) return;
    _profile = _profile.copyWith(username: cleaned);
    await _repository.saveUserProfile(_profile);
    notifyListeners();
  }

  Future<void> recordFlashcardReviewed() async {
    _profile = _profile.copyWith(
      cardsReviewed: _profile.cardsReviewed + 1,
      totalPoints: _profile.totalPoints + 1,
    );
    await _repository.saveUserProfile(_profile);
    notifyListeners();
  }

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
