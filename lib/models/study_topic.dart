/// Modelos de dominio para un temario de estudio (`StudyTopic`) y sus metadatos.
library;

import 'dart:convert';
import 'flashcard.dart';

/// Metadatos descriptivos de un archivo JSON de temario.
class TopicMetadata {
  /// Crea los metadatos de un temario (`course`, `section`, `title`, `description`).
  const TopicMetadata({
    required this.course,
    required this.section,
    required this.title,
    required this.description,
  });

  /// Nombre del curso o asignatura padre.
  final String course;

  /// Identificador corto o slug de la sección.
  final String section;

  /// Título completo del temario.
  final String title;

  /// Descripción resumida del contenido de estudio.
  final String description;

  /// Construye [TopicMetadata] desde JSON aplicando valores por defecto seguros.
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

  /// Convierte los metadatos a mapa JSON.
  Map<String, dynamic> toJson() => {
        'course': course,
        'section': section,
        'title': title,
        'description': description,
      };
}

/// Representa un temario de estudio completo con sus metadatos y lista de [Flashcard].
///
/// Puede provenir de los assets locales precargados (`assets/data/...`) o haber
/// sido creado/importado por el usuario desde el Editor de Memorix.
class StudyTopic {
  /// Crea una instancia inmutable de [StudyTopic].
  const StudyTopic({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.metadata,
    required this.cards,
    this.assetPath,
    this.isCustom = false,
  });

  /// Identificador único del temario.
  final String id;

  /// Identificador de la temática (`StudyCategory`) a la que pertenece.
  final String categoryId;

  /// Título visible del temario en listados y selectores.
  final String title;

  /// Metadatos extraídos del bloque `"metadata"` del JSON.
  final TopicMetadata metadata;

  /// Conjunto ordenado de tarjetas de estudio.
  final List<Flashcard> cards;

  /// Ruta del asset local si procede del paquete inicial de Memorix.
  final String? assetPath;

  /// Indica si el temario fue guardado localmente por el usuario.
  final bool isCustom;

  /// Título limpio sin prefijos numéricos heredados (como `"01. "` o `"2. "`)
  /// para que el número del temario sea siempre dinámico e independiente del nombre.
  String get displayTitle {
    final cleaned = title.replaceFirst(RegExp(r'^\s*\d+\s*[\.\-\)]\s*'), '').trim();
    return cleaned.isEmpty ? title.trim() : cleaned;
  }

  /// Genera el formato JSON portable compatible con los prototipos web/escritorio.
  Map<String, dynamic> toPortableJson() => {
        'metadata': metadata.toJson(),
        'cards': cards.map((c) => c.toJson()).toList(),
      };

  /// Devuelve el JSON portable formateado con sangría legible.
  String toPrettyPortableJson() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(toPortableJson());
  }

  /// Serializa el temario incluyendo claves de persistencia local (`SharedPreferences`).
  Map<String, dynamic> toStorageJson() => {
        'id': id,
        'categoryId': categoryId,
        'title': title,
        'metadata': metadata.toJson(),
        'cards': cards.map((c) => c.toJson()).toList(),
        'isCustom': isCustom,
      };

  /// Reconstruye un [StudyTopic] previamente serializado en `SharedPreferences`.
  factory StudyTopic.fromStorageJson(Map<String, dynamic> json) {
    // Parseamos defensivamente la lista de tarjetas ignorando entradas malformadas.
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

  /// Devuelve una copia del temario con los campos indicados actualizados.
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
