class Flashcard {
  const Flashcard({
    required this.id,
    required this.concept,
    required this.definition,
  });

  final String id;
  final String concept;
  final String definition;

  factory Flashcard.fromJson(Map<String, dynamic> json, {int fallbackIndex = 0}) {
    final rawId = json['id'];
    final concept = (json['concept'] ?? '').toString().trim();
    final definition = (json['definition'] ?? '').toString().trim();
    final id = rawId != null && rawId.toString().trim().isNotEmpty
        ? rawId.toString().trim()
        : 'card_${fallbackIndex + 1}';

    return Flashcard(
      id: id,
      concept: concept,
      definition: definition,
    );
  }

  Map<String, dynamic> toJson() {
    final numericId = int.tryParse(id);
    return {
      'id': numericId ?? id,
      'concept': concept,
      'definition': definition,
    };
  }

  Flashcard copyWith({
    String? id,
    String? concept,
    String? definition,
  }) {
    return Flashcard(
      id: id ?? this.id,
      concept: concept ?? this.concept,
      definition: definition ?? this.definition,
    );
  }
}
