/// Modelo de dominio para una tarjeta de estudio (flashcard) y sus 5 etiquetas
/// creativas de clasificación por icono y color en **Memorix**.
library;

import 'package:flutter/material.dart';

/// Las **5 etiquetas creativas** con las que el estudiante puede clasificar
/// cada tarjeta durante su repaso para cambiar su color e icono identificativo.
enum FlashcardTag {
  /// Concepto muy importante o prioritario (estrella dorada).
  important,

  /// Concepto difícil que requiere atención extra (llama roja).
  hard,

  /// Concepto pendiente de volver a repasar pronto (flechas violeta).
  review,

  /// Concepto fácil o ya dominado (verificado verde esmeralda).
  easy,

  /// Concepto clave de examen o truco esencial (bombilla azul).
  key,
}

/// Propiedades visuales, textos descriptivos y serialización de [FlashcardTag].
extension FlashcardTagX on FlashcardTag {
  /// Clave estable persistida en el campo `"tag"` del JSON de la tarjeta.
  String get key => name;

  /// Nombre corto en español mostrado en los botones y en la tarjeta.
  String get label {
    switch (this) {
      case FlashcardTag.important:
        return 'Importante';
      case FlashcardTag.hard:
        return 'Difícil';
      case FlashcardTag.review:
        return 'Repasar';
      case FlashcardTag.easy:
        return 'Dominada';
      case FlashcardTag.key:
        return 'Clave';
    }
  }

  /// Explicación breve del significado de esta clasificación.
  String get hint {
    switch (this) {
      case FlashcardTag.important:
        return 'Destacada como prioridad';
      case FlashcardTag.hard:
        return 'Te cuesta recordarla';
      case FlashcardTag.review:
        return 'Volver a repasar pronto';
      case FlashcardTag.easy:
        return '¡Ya te la sabes bien!';
      case FlashcardTag.key:
        return 'Dato clave para examen';
    }
  }

  /// Icono creativo asociado a la clasificación.
  IconData get icon {
    switch (this) {
      case FlashcardTag.important:
        return Icons.star_rounded;
      case FlashcardTag.hard:
        return Icons.local_fire_department_rounded;
      case FlashcardTag.review:
        return Icons.autorenew_rounded;
      case FlashcardTag.easy:
        return Icons.check_circle_rounded;
      case FlashcardTag.key:
        return Icons.lightbulb_rounded;
    }
  }

  /// Color principal vibrante que teñirá la tarjeta cuando esté marcada.
  Color get color {
    switch (this) {
      case FlashcardTag.important:
        return const Color(0xFFD97706);
      case FlashcardTag.hard:
        return const Color(0xFFDC2626);
      case FlashcardTag.review:
        return const Color(0xFF7C3AED);
      case FlashcardTag.easy:
        return const Color(0xFF059669);
      case FlashcardTag.key:
        return const Color(0xFF0284C7);
    }
  }

  /// Color secundario de apoyo para degradados suaves en la tarjeta.
  Color get secondaryColor {
    switch (this) {
      case FlashcardTag.important:
        return const Color(0xFFF59E0B);
      case FlashcardTag.hard:
        return const Color(0xFFF97316);
      case FlashcardTag.review:
        return const Color(0xFFA855F7);
      case FlashcardTag.easy:
        return const Color(0xFF10B981);
      case FlashcardTag.key:
        return const Color(0xFF06B6D4);
    }
  }

  /// Convierte una clave de texto almacenada en JSON a su [FlashcardTag] o `null`.
  static FlashcardTag? fromKey(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized = raw.trim().toLowerCase();
    for (final tag in FlashcardTag.values) {
      if (tag.key.toLowerCase() == normalized) return tag;
    }
    return null;
  }
}

/// Modelo inmutable que representa una tarjeta de estudio (flashcard).
///
/// Cada tarjeta consta de un identificador [id], un [concept] (anverso), su
/// [definition] (reverso) y una etiqueta visual opcional [tag] para clasificarla
/// por color e icono durante el estudio.
class Flashcard {
  /// Crea una instancia inmutable de [Flashcard].
  const Flashcard({
    required this.id,
    required this.concept,
    required this.definition,
    this.tag,
  });

  /// Identificador único dentro del temario.
  final String id;

  /// Término, pregunta o concepto principal mostrado en el anverso.
  final String concept;

  /// Explicación, definición o ejemplo mostrado en el reverso.
  final String definition;

  /// Clasificación creativa elegida por el estudiante (o `null` si no está marcada).
  final FlashcardTag? tag;

  /// Deserializa una tarjeta desde JSON, generando un ID alternativo si falta.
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
      tag: FlashcardTagX.fromKey(json['tag']?.toString()),
    );
  }

  /// Serializa la tarjeta preservando IDs numéricos y la etiqueta [tag] si existe.
  Map<String, dynamic> toJson() {
    final numericId = int.tryParse(id);
    return {
      'id': numericId ?? id,
      'concept': concept,
      'definition': definition,
      if (tag != null) 'tag': tag!.key,
    };
  }

  /// Crea una copia con los campos especificados reemplazados.
  ///
  /// Usa [clearTag] en `true` para quitar la clasificación de color e icono.
  Flashcard copyWith({
    String? id,
    String? concept,
    String? definition,
    FlashcardTag? tag,
    bool clearTag = false,
  }) {
    return Flashcard(
      id: id ?? this.id,
      concept: concept ?? this.concept,
      definition: definition ?? this.definition,
      tag: clearTag ? null : (tag ?? this.tag),
    );
  }
}
