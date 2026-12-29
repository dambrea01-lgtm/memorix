class UserProfile {
  const UserProfile({
    this.username = 'Estudiante Memorix',
    this.totalPoints = 0,
    this.gamesPlayed = 0,
    this.correctMatches = 0,
    this.cardsReviewed = 0,
    this.completedTopicIds = const [],
  });

  final String username;
  final int totalPoints;
  final int gamesPlayed;
  final int correctMatches;
  final int cardsReviewed;
  final List<String> completedTopicIds;

  static const int pointsPerLevel = 100;

  int get level => (totalPoints ~/ pointsPerLevel) + 1;

  int get currentLevelPoints => totalPoints % pointsPerLevel;

  double get levelProgress => currentLevelPoints / pointsPerLevel;

  String get rankTitle {
    if (level >= 10) return 'Maestro de Memoria';
    if (level >= 6) return 'Estratega del Repaso';
    if (level >= 3) return 'Explorador Constante';
    return 'Aprendiz Memorix';
  }

  Map<String, dynamic> toJson() => {
        'username': username,
        'totalPoints': totalPoints,
        'gamesPlayed': gamesPlayed,
        'correctMatches': correctMatches,
        'cardsReviewed': cardsReviewed,
        'completedTopicIds': completedTopicIds,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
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
