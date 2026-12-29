/// Modelo de perfil, puntuación y nivel del estudiante en **Memorix**.
library;

/// Perfil local del estudiante en **Memorix**.
///
/// Registra puntuación acumulada, nivel, rango, estadísticas de repaso/juegos
/// y los identificadores de temarios o clases completadas para el progreso.
class UserProfile {
  /// Crea una instancia inmutable de [UserProfile].
  const UserProfile({
    this.username = 'Estudiante Memorix',
    this.totalPoints = 0,
    this.gamesPlayed = 0,
    this.correctMatches = 0,
    this.cardsReviewed = 0,
    this.completedTopicIds = const [],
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

  /// IDs de temarios y clases de escuela completados.
  final List<String> completedTopicIds;

  /// Puntos necesarios para subir cada nivel.
  static const int pointsPerLevel = 100;

  /// Nivel actual del usuario calculado a partir de [totalPoints].
  int get level => (totalPoints ~/ pointsPerLevel) + 1;

  /// Puntos acumulados dentro del nivel actual (0..99).
  int get currentLevelPoints => totalPoints % pointsPerLevel;

  /// Porcentaje normalizado (0.0..1.0) hacia el siguiente nivel.
  double get levelProgress => currentLevelPoints / pointsPerLevel;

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
      };

  /// Reconstruye un [UserProfile] desde JSON aplicando valores iniciales seguros.
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    // Convertimos todos los contadores numéricos de forma segura (int/double -> int).
    return UserProfile(
      username: (json['username'] ?? 'Estudiante Memorix').toString(),
      totalPoints: (json['totalPoints'] as num?)?.toInt() ?? 0,
      gamesPlayed: (json['gamesPlayed'] as num?)?.toInt() ?? 0,
      correctMatches: (json['correctMatches'] as num?)?.toInt() ?? 0,
      cardsReviewed: (json['cardsReviewed'] as num?)?.toInt() ?? 0,
      completedTopicIds: (json['completedTopicIds'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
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
  }) {
    return UserProfile(
      username: username ?? this.username,
      totalPoints: totalPoints ?? this.totalPoints,
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
      correctMatches: correctMatches ?? this.correctMatches,
      cardsReviewed: cardsReviewed ?? this.cardsReviewed,
      completedTopicIds: completedTopicIds ?? this.completedTopicIds,
    );
  }
}
