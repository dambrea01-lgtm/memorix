import 'dart:convert';
import 'flashcard.dart';

class TopicMetadata {
  const TopicMetadata({
    required this.course,
    required this.section,
    required this.title,
    required this.description,
  });

  final String course;
  final String section;
  final String title;
  final String description;

  factory TopicMetadata.fromJson(Map<String, dynamic>? json, {String fallbackTitle = 'Sin título'}) {
    if (json == null) {
      return TopicMetadata(
        course: 'General',
        section: 'general',
        title: fallbackTitle,
        description: '',
      );
    }
    return TopicMetadata(
      course: (json['course'] ?? 'General').toString().trim(),
      section: (json['section'] ?? 'general').toString().trim(),
      title: (json['title'] ?? fallbackTitle).toString().trim(),
      description: (json['description'] ?? '').toString().trim(),
    );
  }

  Map<String, dynamic> toJson() => {
        'course': course,
        'section': section,
        'title': title,
        'description': description,
      };
}

class StudyTopic {
  const StudyTopic({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.metadata,
    required this.cards,
    this.assetPath,
    this.isCustom = false,
  });

  final String id;
  final String categoryId;
  final String title;
  final TopicMetadata metadata;
  final List<Flashcard> cards;
  final String? assetPath;
  final bool isCustom;

  /// Generates the clean portable JSON format compatible with Memorix desktop/web prototypes.
  Map<String, dynamic> toPortableJson() => {
        'metadata': metadata.toJson(),
        'cards': cards.map((c) => c.toJson()).toList(),
      };

  String toPrettyPortableJson() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(toPortableJson());
  }

  Map<String, dynamic> toStorageJson() => {
        'id': id,
        'categoryId': categoryId,
        'title': title,
        'metadata': metadata.toJson(),
        'cards': cards.map((c) => c.toJson()).toList(),
        'isCustom': isCustom,
      };

  factory StudyTopic.fromStorageJson(Map<String, dynamic> json) {
    final cardsRaw = (json['cards'] as List<dynamic>? ?? []);
    final cards = <Flashcard>[];
    for (var i = 0; i < cardsRaw.length; i++) {
      final item = cardsRaw[i];
      if (item is Map<String, dynamic>) {
        cards.add(Flashcard.fromJson(item, fallbackIndex: i));
      }
    }
    final title = (json['title'] ?? 'Temario personalizado').toString().trim();
    return StudyTopic(
      id: (json['id'] ?? '').toString(),
      categoryId: (json['categoryId'] ?? '').toString(),
      title: title,
      metadata: TopicMetadata.fromJson(
        json['metadata'] as Map<String, dynamic>?,
        fallbackTitle: title,
      ),
      cards: cards,
      isCustom: json['isCustom'] == true,
    );
  }

  StudyTopic copyWith({
    String? id,
    String? categoryId,
    String? title,
    TopicMetadata? metadata,
    List<Flashcard>? cards,
    String? assetPath,
    bool? isCustom,
  }) {
    return StudyTopic(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      title: title ?? this.title,
      metadata: metadata ?? this.metadata,
      cards: cards ?? this.cards,
      assetPath: assetPath ?? this.assetPath,
      isCustom: isCustom ?? this.isCustom,
    );
  }
}
