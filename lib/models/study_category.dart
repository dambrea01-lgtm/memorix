/// Modelo de dominio para una temática o asignatura que agrupa varios temarios.
library;

import 'study_topic.dart';

/// Representa una **Temática** o asignatura (p. ej. Flutter, Java Avanzado)
/// que agrupa múltiples temarios ([StudyTopic]) y personalización visual.
class StudyCategory {
  /// Crea una instancia inmutable de [StudyCategory].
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

  /// Identificador único (slug) de la temática.
  final String id;

  /// Nombre visible de la temática.
  final String title;

  /// Descripción corta del área de conocimiento.
  final String description;

  /// Clave de icono mapeada por `AppIcons.fromKey`.
  final String icon;

  /// Color temático en formato `#RRGGBB`.
  final String colorHex;

  /// Lista de temarios JSON pertenecientes a esta temática.
  final List<StudyTopic> topics;

  /// Puntos requeridos para el futuro sistema de desbloqueo progresivo.
  final int requiredPoints;

  /// Indica si la temática fue creada por el usuario.
  final bool isCustom;

  /// Número total de tarjetas sumando todos los temarios de la temática.
  int get totalCards => topics.fold(0, (sum, topic) => sum + topic.cards.length);

  /// Serializa los metadatos de la temática para almacenamiento local.
  Map<String, dynamic> toStorageJson() => {
        'id': id,
        'title': title,
        'description': description,
        'icon': icon,
        'colorHex': colorHex,
        'requiredPoints': requiredPoints,
        'isCustom': isCustom,
      };

  /// Reconstruye una [StudyCategory] a partir de JSON persistido localmente.
  factory StudyCategory.fromStorageJson(
    Map<String, dynamic> json, {
    List<StudyTopic> topics = const [],
  }) {
    // Aplicamos valores por defecto seguros para icono y color ante datos incompletos.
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

  /// Devuelve una copia inmutable de la temática con los campos actualizados.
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
