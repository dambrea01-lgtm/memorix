/// Gestor de estado reactivo global de **Memorix** (`ChangeNotifier`).
///
/// Controla autenticación local con cifrado por clave maestra, aislamiento
/// de datos por usuario, CRUD completo de temáticas/temarios/tarjetas/clases
/// de Escuela y estadísticas del perfil.
library;

import 'package:flutter/foundation.dart';

import '../core/security/local_crypto_service.dart';
import '../data/memorix_repository.dart';
import '../models/flashcard.dart';
import '../models/school_lesson.dart';
import '../models/study_category.dart';
import '../models/study_topic.dart';
import '../models/user_account.dart';
import '../models/user_profile.dart';

/// Resultado de una operación de autenticación o borrado de cuenta.
class AuthActionResult {
  /// Crea un resultado indicando éxito o mensaje de error amigable en español.
  const AuthActionResult({required this.success, this.error});

  /// `true` si la operación se completó satisfactoriamente.
  final bool success;

  /// Mensaje descriptivo de error si [success] es `false`.
  final String? error;
}

/// Gestor de estado reactivo global de **Memorix** basado en [ChangeNotifier].
class MemorixStore extends ChangeNotifier {
  /// Crea el store inyectando un [repository] personalizado o el predeterminado.
  MemorixStore({MemorixRepository? repository})
      : _repository = repository ?? MemorixRepository();

  final MemorixRepository _repository;

  List<UserAccount> _accounts = [];
  UserAccount? _activeAccount;
  /// Contraseña en memoria exclusiva de la sesión abierta para cifrar y
  /// descifrar el archivo `.vault.json` del usuario (se limpia al cerrar sesión).
  String? _activeSessionPassword;

  List<StudyCategory> _categories = [];
  List<SchoolLesson> _schoolLessons = [];
  UserProfile _profile = const UserProfile();

  bool _isLoading = true;
  String? _errorMessage;

  String? _selectedCategoryId;
  String? _selectedTopicId;

  /// Lista inmutable de cuentas locales registradas en el dispositivo.
  List<UserAccount> get accounts => List.unmodifiable(_accounts);

  /// Cuenta actualmente autenticada, o `null` si estamos en inicio de sesión.
  UserAccount? get activeAccount => _activeAccount;

  /// Indica si hay una sesión de usuario activa.
  bool get isAuthenticated => _activeAccount != null;

  /// Lista inmutable de todas las temáticas del usuario activo.
  List<StudyCategory> get categories => List.unmodifiable(_categories);

  /// Lista inmutable de todas las clases de Escuela del usuario activo.
  List<SchoolLesson> get schoolLessons => List.unmodifiable(_schoolLessons);

  /// Perfil actual del estudiante con puntos, nivel y estadísticas.
  UserProfile get profile => _profile;

  /// Indica si la app está cargando inicialmente cuentas y datos locales.
  bool get isLoading => _isLoading;

  /// Mensaje de error de arranque si falló la carga inicial, o `null`.
  String? get errorMessage => _errorMessage;

  /// Suma total de temarios disponibles en la cuenta activa.
  int get totalTopicsCount =>
      _categories.fold(0, (sum, cat) => sum + cat.topics.length);

  /// Suma total de tarjetas de estudio en la cuenta activa.
  int get totalCardsCount =>
      _categories.fold(0, (sum, cat) => sum + cat.totalCards);

  /// Lista de temarios que contienen al menos una tarjeta (aptos para minijuegos).
  List<StudyTopic> get playableTopics => _categories
      .expand((c) => c.topics)
      .where((t) => t.cards.isNotEmpty)
      .toList();

  /// Indica si existe al menos un temario con tarjetas para poder jugar.
  bool get hasPlayableTopics => playableTopics.isNotEmpty;

  /// Cantidad de temarios guardados por el usuario activo.
  int get customTopicsCount => totalTopicsCount;

  /// Cantidad de clases de Escuela del usuario activo.
  int get customSchoolLessonsCount => _schoolLessons.length;

  /// Devuelve las clases de Escuela asociadas a una asignatura [categoryId].
  List<SchoolLesson> lessonsForCategory(String categoryId) {
    return _schoolLessons.where((l) => l.categoryId == categoryId).toList();
  }

  /// Busca la primera clase del Profesor Memo vinculada directamente al tema [topicId].
  SchoolLesson? lessonForTopic(String topicId) {
    for (final lesson in _schoolLessons) {
      if (lesson.topicId == topicId) return lesson;
    }
    return null;
  }

  /// Devuelve la siguiente clase del Profesor Memo disponible dentro de la
  /// misma asignatura siguiendo el orden de sus temarios (saltando temas sin
  /// clase), o `null` si [current] ya es la última clase de esa asignatura.
  SchoolLesson? nextLessonAfter(SchoolLesson current) {
    final ordered = <SchoolLesson>[];
    final seenIds = <String>{};

    final cat = categoryById(current.categoryId);
    if (cat != null) {
      for (final topic in cat.topics) {
        final linked = lessonForTopic(topic.id);
        if (linked != null && seenIds.add(linked.id)) {
          ordered.add(linked);
        }
      }
    }

    for (final lesson in lessonsForCategory(current.categoryId)) {
      if (seenIds.add(lesson.id)) {
        ordered.add(lesson);
      }
    }

    final idx = ordered.indexWhere((l) => l.id == current.id);
    if (idx < 0 || idx + 1 >= ordered.length) return null;
    return ordered[idx + 1];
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

  /// Busca un temario por su [topicId] recorriendo todas las temáticas.
  StudyTopic? topicById(String topicId) {
    for (final c in _categories) {
      for (final t in c.topics) {
        if (t.id == topicId) return t;
      }
    }
    return null;
  }

  // ==================== INICIALIZACIÓN Y AUTENTICACIÓN ====================

  /// Inicializa el almacén cargando el listado de usuarios locales.
  ///
  /// Como cada bóveda de usuario está cifrada con su propia contraseña, al
  /// arrancar se muestra la pantalla de inicio multiusuario para que cada
  /// persona elija su perfil y desbloquee su archivo `.json` cifrado.
  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _accounts = await _repository.loadAccounts();
    } catch (e) {
      _errorMessage = 'No se pudieron cargar los datos locales: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Crea un nuevo perfil local exigiendo una **contraseña segura** (mín. 8
  /// caracteres, mayúscula, minúscula y número), cifra todos sus datos en un
  /// archivo `.json` local exclusivo y abre sesión automáticamente.
  Future<AuthActionResult> registerAccount({
    required String username,
    required String password,
  }) async {
    final cleanName = username.trim();
    if (cleanName.isEmpty) {
      return const AuthActionResult(
        success: false,
        error: 'Introduce un nick para tu usuario.',
      );
    }
    final strength = LocalCryptoService.evaluatePassword(password);
    if (!strength.isValid) {
      return AuthActionResult(
        success: false,
        error: strength.validationError,
      );
    }
    final duplicate = _accounts.any(
      (a) => a.username.toLowerCase() == cleanName.toLowerCase(),
    );
    if (duplicate) {
      return const AuthActionResult(
        success: false,
        error: 'Ya existe un usuario con ese nick. Elige otro.',
      );
    }

    // Ciframos la contraseña y generamos un ID único (apto para varios usuarios).
    final encrypted = LocalCryptoService.encryptPassword(password);

    final newAccount = UserAccount(
      id: 'usr_${DateTime.now().microsecondsSinceEpoch}_${_accounts.length + 1}',
      username: cleanName,
      encryptedPassword: encrypted,
      createdAtIso: DateTime.now().toIso8601String(),
    );

    _accounts = [..._accounts, newAccount];
    await _repository.saveAccounts(_accounts);

    // Sembramos y ciframos el currículum inicial con la contraseña personal del usuario.
    final starterWorkspace =
        await _repository.loadNewUserStarterWorkspace(username: cleanName);
    await _repository.saveAccountWorkspace(
      newAccount.id,
      starterWorkspace,
      password: password,
    );

    await _activateAccount(newAccount, password: password);
    await _repository.saveActiveAccountId(newAccount.id);
    notifyListeners();
    return const AuthActionResult(success: true);
  }

  /// Verifica [password] y descifra el archivo `.json` personal del usuario [accountId].
  Future<AuthActionResult> loginAccount({
    required String accountId,
    required String password,
  }) async {
    UserAccount? target;
    for (final acc in _accounts) {
      if (acc.id == accountId) {
        target = acc;
        break;
      }
    }
    if (target == null) {
      return const AuthActionResult(
        success: false,
        error: 'Usuario no encontrado.',
      );
    }

    final ok = LocalCryptoService.verifyPassword(
      payload: target.encryptedPassword,
      candidatePassword: password,
    );
    if (!ok) {
      return const AuthActionResult(
        success: false,
        error: 'Contraseña incorrecta. Inténtalo de nuevo.',
      );
    }

    await _activateAccount(target, password: password);
    await _repository.saveActiveAccountId(target.id);
    notifyListeners();
    return const AuthActionResult(success: true);
  }

  /// Cierra la sesión actual, limpia la clave de memoria y vuelve a la pantalla multiusuario.
  Future<void> logout() async {
    _activeAccount = null;
    _activeSessionPassword = null;
    _categories = [];
    _schoolLessons = [];
    _profile = const UserProfile();
    _selectedCategoryId = null;
    _selectedTopicId = null;
    await _repository.saveActiveAccountId(null);
    notifyListeners();
  }

  /// Comprueba la contraseña de una cuenta [accountId] antes de permitir su borrado.
  bool verifyAccountPassword({
    required String accountId,
    required String password,
  }) {
    for (final acc in _accounts) {
      if (acc.id == accountId) {
        return LocalCryptoService.verifyPassword(
          payload: acc.encryptedPassword,
          candidatePassword: password,
        );
      }
    }
    return false;
  }

  /// Elimina permanentemente un perfil y TODOS sus datos tras verificar su contraseña.
  Future<AuthActionResult> deleteAccount({
    required String accountId,
    required String password,
  }) async {
    final valid = verifyAccountPassword(
      accountId: accountId,
      password: password,
    );
    if (!valid) {
      return const AuthActionResult(
        success: false,
        error: 'Contraseña incorrecta. Eliminación cancelada.',
      );
    }

    await _repository.deleteAccountWorkspace(accountId);
    _accounts = _accounts.where((a) => a.id != accountId).toList();
    await _repository.saveAccounts(_accounts);

    if (_activeAccount?.id == accountId) {
      await logout();
    } else {
      notifyListeners();
    }
    return const AuthActionResult(success: true);
  }

  /// Devuelve la vista previa del archivo `.json` cifrado del usuario activo
  /// (demostrando que sus datos locales están completamente cifrados).
  Future<String> getEncryptedAccountsJsonPreview() {
    return _repository.loadRawAccountsPrettyJson(accountId: _activeAccount?.id);
  }

  /// Devuelve el contenido sin procesar de la bóveda cifrada de [accountId] (para pruebas).
  Future<String?> getRawEncryptedVaultForTesting(String accountId) {
    return _repository.loadRawEncryptedUserVaultString(accountId);
  }

  Future<void> _activateAccount(
    UserAccount account, {
    required String password,
  }) async {
    _activeAccount = account;
    _activeSessionPassword = password;
    final workspace = await _repository.loadAccountWorkspace(
      account,
      password: password,
    );
    _categories = workspace.categories;
    _schoolLessons = workspace.schoolLessons;
    _profile = workspace.profile;
    _syncSelectionAfterChange();
  }

  Future<void> _persistActiveWorkspace() async {
    final acc = _activeAccount;
    final pass = _activeSessionPassword;
    if (acc == null || pass == null) return;
    await _repository.saveAccountWorkspace(
      acc.id,
      AccountWorkspaceData(
        categories: _categories,
        schoolLessons: _schoolLessons,
        profile: _profile,
      ),
      password: pass,
    );
  }

  void _syncSelectionAfterChange() {
    if (_categories.isEmpty) {
      _selectedCategoryId = null;
      _selectedTopicId = null;
      return;
    }
    final cat = selectedCategory ?? _categories.first;
    _selectedCategoryId = cat.id;
    if (cat.topics.isEmpty) {
      _selectedTopicId = null;
    } else if (!cat.topics.any((t) => t.id == _selectedTopicId)) {
      _selectedTopicId = cat.topics.first.id;
    }
  }

  // ==================== SELECCIÓN Y CRUD DE CONTENIDO ====================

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

  /// Crea y persiste localmente una nueva temática personalizada en la cuenta activa.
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

    _categories = [..._categories, newCategory];
    _selectedCategoryId = newCategory.id;
    _selectedTopicId = null;
    await _persistActiveWorkspace();
    notifyListeners();
    return newCategory;
  }

  /// Actualiza el nombre, descripción, icono o color de una asignatura existente.
  Future<void> updateCategory({
    required String id,
    required String title,
    required String description,
    required String icon,
    required String colorHex,
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return;

    _categories = _categories.map((cat) {
      if (cat.id != id) return cat;
      return cat.copyWith(
        title: cleanTitle,
        description: description.trim().isEmpty
            ? cat.description
            : description.trim(),
        icon: icon,
        colorHex: colorHex,
      );
    }).toList();

    await _persistActiveWorkspace();
    notifyListeners();
  }

  /// Elimina una temática completa junto con todos sus temarios y clases vinculadas.
  Future<void> deleteCategory(String categoryId) async {
    _categories = _categories.where((c) => c.id != categoryId).toList();
    _schoolLessons =
        _schoolLessons.where((l) => l.categoryId != categoryId).toList();
    _syncSelectionAfterChange();
    await _persistActiveWorkspace();
    notifyListeners();
  }

  /// Guarda o actualiza un temario JSON en la cuenta activa.
  Future<void> saveCustomTopic(StudyTopic topic) async {
    final cleanTopic = topic.copyWith(isCustom: true);
    _categories = _categories.map((cat) {
      if (cat.id != cleanTopic.categoryId) return cat;
      final updatedTopics = List<StudyTopic>.from(cat.topics);
      final idx = updatedTopics.indexWhere((t) => t.id == cleanTopic.id);
      if (idx >= 0) {
        updatedTopics[idx] = cleanTopic;
      } else {
        updatedTopics.add(cleanTopic);
      }
      return cat.copyWith(topics: updatedTopics);
    }).toList();

    _selectedCategoryId = cleanTopic.categoryId;
    _selectedTopicId = cleanTopic.id;
    await _persistActiveWorkspace();
    notifyListeners();
  }

  /// Actualiza la lista completa de tarjetas de un temario (añadir, editar o borrar tarjetas).
  Future<void> updateTopicCards(
    String topicId,
    List<Flashcard> updatedCards,
  ) async {
    _categories = _categories.map((cat) {
      final updatedTopics = cat.topics.map((t) {
        if (t.id != topicId) return t;
        return t.copyWith(cards: List<Flashcard>.from(updatedCards));
      }).toList();
      return cat.copyWith(topics: updatedTopics);
    }).toList();

    await _persistActiveWorkspace();
    notifyListeners();
  }

  /// Asigna o limpia (`null`) la etiqueta creativa [tag] de una tarjeta concreta
  /// dentro de [topicId] y persiste el cambio al instante en la cuenta activa.
  Future<void> setFlashcardTag({
    required String topicId,
    required String cardId,
    required FlashcardTag? tag,
  }) async {
    _categories = _categories.map((cat) {
      final updatedTopics = cat.topics.map((t) {
        if (t.id != topicId) return t;
        final updatedCards = t.cards.map((c) {
          if (c.id != cardId) return c;
          return tag == null
              ? c.copyWith(clearTag: true)
              : c.copyWith(tag: tag);
        }).toList();
        return t.copyWith(cards: updatedCards);
      }).toList();
      return cat.copyWith(topics: updatedTopics);
    }).toList();

    await _persistActiveWorkspace();
    notifyListeners();
  }

  /// Elimina un temario completo de la cuenta activa por su [topicId].
  Future<void> deleteCustomTopic(String topicId) async {
    _categories = _categories.map((cat) {
      final filtered = cat.topics.where((t) => t.id != topicId).toList();
      return cat.copyWith(topics: filtered);
    }).toList();
    _syncSelectionAfterChange();
    await _persistActiveWorkspace();
    notifyListeners();
  }

  /// Guarda o actualiza una clase de la sección Escuela en la cuenta activa.
  Future<void> saveCustomSchoolLesson(SchoolLesson lesson) async {
    final cleanLesson = lesson.copyWith(isCustom: true);
    final updated = List<SchoolLesson>.from(_schoolLessons);
    final existingIndex = updated.indexWhere((l) => l.id == cleanLesson.id);
    if (existingIndex >= 0) {
      updated[existingIndex] = cleanLesson;
    } else {
      updated.add(cleanLesson);
    }

    _schoolLessons = updated;
    await _persistActiveWorkspace();
    notifyListeners();
  }

  /// Elimina una clase de la Escuela por su [lessonId].
  Future<void> deleteCustomSchoolLesson(String lessonId) async {
    _schoolLessons = _schoolLessons.where((l) => l.id != lessonId).toList();
    await _persistActiveWorkspace();
    notifyListeners();
  }

  /// Importa opcionalmente el paquete de ejemplo (5 temáticas, 19 temarios, 19 clases)
  /// dentro del perfil actual sin sobrescribir los temarios ya creados.
  Future<int> importSampleStarterPack() async {
    final pack = await _repository.loadBundledSamplePack();
    var addedTopics = 0;

    final catMap = <String, StudyCategory>{
      for (final c in _categories) c.id: c,
    };

    for (final sampleCat in pack.categories) {
      if (!catMap.containsKey(sampleCat.id)) {
        catMap[sampleCat.id] = sampleCat;
        addedTopics += sampleCat.topics.length;
      }
    }

    final existingLessonIds = _schoolLessons.map((l) => l.id).toSet();
    final mergedLessons = List<SchoolLesson>.from(_schoolLessons);
    for (final sampleLesson in pack.lessons) {
      if (!existingLessonIds.contains(sampleLesson.id)) {
        mergedLessons.add(sampleLesson);
      }
    }

    _categories = catMap.values.toList();
    _schoolLessons = mergedLessons;
    _syncSelectionAfterChange();
    await _persistActiveWorkspace();
    notifyListeners();
    return addedTopics;
  }

  // ==================== PROGRESO Y ESTADÍSTICAS ====================

  /// Actualiza el nombre visible del usuario tanto en el perfil como en su cuenta local.
  Future<void> updateUsername(String newName) async {
    final cleaned = newName.trim();
    if (cleaned.isEmpty) return;
    _profile = _profile.copyWith(username: cleaned);
    if (_activeAccount != null) {
      final updatedAcc = _activeAccount!.copyWith(username: cleaned);
      _activeAccount = updatedAcc;
      _accounts = _accounts
          .map((a) => a.id == updatedAcc.id ? updatedAcc : a)
          .toList();
      await _repository.saveAccounts(_accounts);
    }
    await _persistActiveWorkspace();
    notifyListeners();
  }

  /// Suma 1 tarjeta repasada y +1 punto de experiencia al voltear una flashcard.
  /// Si [markTopicCompleted] es `true`, marca el temario [topicId] como repasado.
  Future<void> recordFlashcardReviewed({
    String? topicId,
    bool markTopicCompleted = false,
  }) async {
    final completedCards =
        List<String>.from(_profile.completedFlashcardTopicIds);
    final completedAll = List<String>.from(_profile.completedTopicIds);
    if (markTopicCompleted && topicId != null && topicId.isNotEmpty) {
      if (!completedCards.contains(topicId)) completedCards.add(topicId);
      if (!completedAll.contains(topicId)) completedAll.add(topicId);
    }

    _profile = _profile.copyWith(
      cardsReviewed: _profile.cardsReviewed + 1,
      totalPoints: _profile.totalPoints + 1,
      completedFlashcardTopicIds: completedCards,
      completedTopicIds: completedAll,
    );
    await _persistActiveWorkspace();
    notifyListeners();
  }

  /// Marca una clase de Escuela como completada (+15 pts la primera vez, +5 pts al repetir).
  Future<void> recordSchoolLessonCompleted(String lessonId) async {
    final completedLessons = List<String>.from(_profile.completedLessonIds);
    final completedAll = List<String>.from(_profile.completedTopicIds);
    final isFirstTime = !completedLessons.contains(lessonId);
    if (isFirstTime) completedLessons.add(lessonId);
    if (!completedAll.contains(lessonId)) completedAll.add(lessonId);

    _profile = _profile.copyWith(
      totalPoints: _profile.totalPoints + (isFirstTime ? 15 : 5),
      completedLessonIds: completedLessons,
      completedTopicIds: completedAll,
    );
    await _persistActiveWorkspace();
    notifyListeners();
  }

  /// Registra la finalización de una partida de minijuego (`match`, `memory`,
  /// `quiz`, `true_false`) y suma puntos al perfil.
  Future<void> recordGameSession({
    required String topicId,
    required int earnedPoints,
    required int correctMatches,
    String gameType = 'match',
    bool completed = false,
  }) async {
    final safePoints = earnedPoints < 0 ? 0 : earnedPoints;
    final completedAll = List<String>.from(_profile.completedTopicIds);
    final gamesMap = Map<String, List<String>>.from(
      _profile.completedGamesByTopic.map(
        (k, v) => MapEntry(k, List<String>.from(v)),
      ),
    );

    if (completed) {
      if (!completedAll.contains(topicId)) completedAll.add(topicId);
      final list = gamesMap[topicId] ?? <String>[];
      if (!list.contains(gameType)) {
        list.add(gameType);
        gamesMap[topicId] = list;
      }
    }

    _profile = _profile.copyWith(
      totalPoints: _profile.totalPoints + safePoints,
      gamesPlayed: _profile.gamesPlayed + 1,
      correctMatches: _profile.correctMatches + correctMatches,
      completedTopicIds: completedAll,
      completedGamesByTopic: gamesMap,
    );
    await _persistActiveWorkspace();
    notifyListeners();
  }
}
