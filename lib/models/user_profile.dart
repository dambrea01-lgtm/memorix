/// Modelo de perfil, puntuación, nivel y seguimiento granular de progreso en **Memorix**.
library;

/// Perfil local del estudiante en **Memorix**.
///
/// Registra puntuación acumulada, nivel, rango, estadísticas de repaso/juegos
/// y seguimiento separado de:
/// - [completedLessonIds]: clases de Escuela leídas hasta el final.
/// - [completedFlashcardTopicIds]: temarios cuyas flashcards se han repasado.
/// - [completedGamesByTopic]: minijuegos distintos superados en cada temario
///   (`match`, `memory`, `quiz`, `true_false`).
class UserProfile {
  /// Crea una instancia inmutable de [UserProfile].
  const UserProfile({
    this.username = 'Estudiante Memorix',
    this.totalPoints = 0,
    this.gamesPlayed = 0,
    this.correctMatches = 0,
    this.cardsReviewed = 0,
    this.completedTopicIds = const [],
    this.completedLessonIds = const [],
    this.completedFlashcardTopicIds = const [],
    this.completedGamesByTopic = const {},
  });

  /// Nombre o alias elegido por el usuario.
  final String username;

  /// Puntos totales (XP) acumulados entre flashcards, escuela y minijuegos.
  final int totalPoints;

  /// Cantidad total de partidas jugadas en la zona de juegos.
  final int gamesPlayed;

  /// Total histórico de aciertos/parejas conectadas en los minijuegos.
  final int correctMatches;

  /// Total de tarjetas volteadas en modo estudio.
  final int cardsReviewed;

  /// Lista histórica general de IDs completados (compatibilidad con versiones previas).
  final List<String> completedTopicIds;

  /// Identificadores de clases de Escuela completadas.
  final List<String> completedLessonIds;

  /// Identificadores de temarios cuyas tarjetas ya han sido repasadas.
  final List<String> completedFlashcardTopicIds;

  /// Mapa `topicId -> lista de claves de minijuegos superados` (`match`, `memory`, `quiz`, `true_false`).
  final Map<String, List<String>> completedGamesByTopic;

  /// Puntos necesarios para subir cada nivel.
  static const int pointsPerLevel = 100;

  /// Nivel actual del usuario calculado a partir de [totalPoints].
  int get level => (totalPoints ~/ pointsPerLevel) + 1;

  /// Puntos acumulados dentro del nivel actual (0..99).
  int get currentLevelPoints => totalPoints % pointsPerLevel;

  /// Porcentaje normalizado (0.0..1.0) hacia el siguiente nivel.
  double get levelProgress => currentLevelPoints / pointsPerLevel;

  /// Indica si la clase [lessonId] ya fue leída y completada.
  bool isLessonCompleted(String lessonId) =>
      completedLessonIds.contains(lessonId) ||
      completedTopicIds.contains(lessonId);

  /// Indica si las flashcards del temario [topicId] fueron completadas/repasadas.
  bool isFlashcardsCompleted(String topicId) =>
      completedFlashcardTopicIds.contains(topicId);

  /// Lista de minijuegos distintos superados para [topicId].
  List<String> completedGamesForTopic(String topicId) =>
      completedGamesByTopic[topicId] ?? const [];

  /// Número de minijuegos distintos superados para [topicId] (0..4).
  int gamesCompletedCountForTopic(String topicId) =>
      completedGamesForTopic(topicId).length;

  /// Indica si el tema [topicId] tiene al menos tarjetas, clase o juego completado.
  bool hasAnyProgressForTopic(String topicId, {String? lessonId}) {
    if (isFlashcardsCompleted(topicId)) return true;
    if (gamesCompletedCountForTopic(topicId) > 0) return true;
    if (lessonId != null && isLessonCompleted(lessonId)) return true;
    return completedTopicIds.contains(topicId);
  }

  /// Título de rango desbloqueado según el [level] actual.
  String get rankTitle {
    if (level >= 10) return 'Maestro de Memoria';
    if (level >= 6) return 'Estratega del Repaso';
    if (level >= 3) return 'Explorador Constante';
    return 'Aprendiz Memorix';
  }

  /// Serializa el perfil completo a un mapa JSON para `SharedPreferences`.
  Map<String, dynamic> toJson() => {
        'username': username,
        'totalPoints': totalPoints,
        'gamesPlayed': gamesPlayed,
        'correctMatches': correctMatches,
        'cardsReviewed': cardsReviewed,
        'completedTopicIds': completedTopicIds,
        'completedLessonIds': completedLessonIds,
        'completedFlashcardTopicIds': completedFlashcardTopicIds,
        'completedGamesByTopic': completedGamesByTopic,
      };

  /// Reconstruye un [UserProfile] desde JSON aplicando valores iniciales seguros.
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawGames = json['completedGamesByTopic'];
    final parsedGames = <String, List<String>>{};
    if (rawGames is Map<String, dynamic>) {
      for (final entry in rawGames.entries) {
        if (entry.value is List) {
          parsedGames[entry.key] =
              (entry.value as List).map((e) => e.toString()).toList();
        }
      }
    }

    return UserProfile(
      username: (json['username'] ?? 'Estudiante Memorix').toString(),
      totalPoints: (json['totalPoints'] as num?)?.toInt() ?? 0,
      gamesPlayed: (json['gamesPlayed'] as num?)?.toInt() ?? 0,
      correctMatches: (json['correctMatches'] as num?)?.toInt() ?? 0,
      cardsReviewed: (json['cardsReviewed'] as num?)?.toInt() ?? 0,
      completedTopicIds: (json['completedTopicIds'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      completedLessonIds: (json['completedLessonIds'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      completedFlashcardTopicIds:
          (json['completedFlashcardTopicIds'] as List<dynamic>? ?? [])
              .map((e) => e.toString())
              .toList(),
      completedGamesByTopic: parsedGames,
    );
  }

  /// Devuelve una copia del perfil con los campos indicados actualizados.
  UserProfile copyWith({
    String? username,
    int? totalPoints,
    int? gamesPlayed,
    int? correctMatches,
    int? cardsReviewed,
    List<String>? completedTopicIds,
    List<String>? completedLessonIds,
    List<String>? completedFlashcardTopicIds,
    Map<String, List<String>>? completedGamesByTopic,
  }) {
    return UserProfile(
      username: username ?? this.username,
      totalPoints: totalPoints ?? this.totalPoints,
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
      correctMatches: correctMatches ?? this.correctMatches,
      cardsReviewed: cardsReviewed ?? this.cardsReviewed,
      completedTopicIds: completedTopicIds ?? this.completedTopicIds,
      completedLessonIds: completedLessonIds ?? this.completedLessonIds,
      completedFlashcardTopicIds:
          completedFlashcardTopicIds ?? this.completedFlashcardTopicIds,
      completedGamesByTopic:
          completedGamesByTopic ?? this.completedGamesByTopic,
    );
  }
}
