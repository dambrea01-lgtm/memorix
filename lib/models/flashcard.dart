/// Modelo de dominio para una tarjeta de estudio (flashcard) de **Memorix**.
library;

/// Modelo inmutable que representa una tarjeta de estudio (flashcard).
///
/// Cada tarjeta consta de un identificador [id], un [concept] (anverso) y su
/// [definition] (reverso), y se utiliza tanto en el modo de repaso como en
/// todos los minijuegos educativos de Memorix.
class Flashcard {
  /// Crea una instancia inmutable de [Flashcard].
  const Flashcard({
    required this.id,
    required this.concept,
    required this.definition,
  });

  /// Identificador único dentro del temario JSON.
  final String id;

  /// Término, pregunta o concepto principal mostrado en el anverso.
  final String concept;

  /// Explicación, definición o ejemplo mostrado en el reverso.
  final String definition;

  /// Deserializa una tarjeta desde JSON, generando un ID alternativo si falta.
  factory Flashcard.fromJson(Map<String, dynamic> json, {int fallbackIndex = 0}) {
    // Limpiamos espacios sobrantes y generamos un ID secuencial si el JSON no lo trae.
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

  /// Serializa la tarjeta preservando IDs numéricos cuando sea posible.
  Map<String, dynamic> toJson() {
    // Mantenemos el ID como entero si es numérico para compatibilidad con JSON originales.
    final numericId = int.tryParse(id);
    return {
      'id': numericId ?? id,
      'concept': concept,
      'definition': definition,
    };
  }

  /// Crea una copia con los campos especificados reemplazados.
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
