import 'study_topic.dart';

class StudyCategory {
  const StudyCategory({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.colorHex,
    required this.topics,
    this.requiredPoints = 0,
    this.isCustom = false,
  });

  final String id;
  final String title;
  final String description;
  final String icon;
  final String colorHex;
  final List<StudyTopic> topics;
  final int requiredPoints;
  final bool isCustom;

  int get totalCards => topics.fold(0, (sum, topic) => sum + topic.cards.length);

  Map<String, dynamic> toStorageJson() => {
        'id': id,
        'title': title,
        'description': description,
        'icon': icon,
        'colorHex': colorHex,
        'requiredPoints': requiredPoints,
        'isCustom': isCustom,
      };

  factory StudyCategory.fromStorageJson(
    Map<String, dynamic> json, {
    List<StudyTopic> topics = const [],
  }) {
    return StudyCategory(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Sin nombre').toString(),
      description: (json['description'] ?? '').toString(),
      icon: (json['icon'] ?? 'book').toString(),
      colorHex: (json['colorHex'] ?? '#6C63FF').toString(),
      requiredPoints: (json['requiredPoints'] as num?)?.toInt() ?? 0,
      isCustom: json['isCustom'] == true,
      topics: topics,
    );
  }

  StudyCategory copyWith({
    String? id,
    String? title,
    String? description,
    String? icon,
    String? colorHex,
    List<StudyTopic>? topics,
    int? requiredPoints,
    bool? isCustom,
  }) {
    return StudyCategory(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      colorHex: colorHex ?? this.colorHex,
      topics: topics ?? this.topics,
      requiredPoints: requiredPoints ?? this.requiredPoints,
      isCustom: isCustom ?? this.isCustom,
    );
  }
}
