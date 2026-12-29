/// Modelos de dominio y catálogo de 20 animaciones para la sección **Escuela**.
library;

import 'dart:convert';
import 'package:flutter/material.dart';

/// Catálogo de las 20 animaciones modernas y expresivas del Prof. Memo
/// disponibles en el escenario de Flutter Flame de la sección Escuela.
///
/// Cada valor se serializa usando [key] (nombre del enum) dentro de los
/// archivos JSON de lecciones escolares (`assets/data/school_lessons.json`
/// o clases creadas por el usuario).
enum ProfessorAnimation {
  /// Saludo entusiasta con mano levantada, guiño de ojo y destellos.
  greeting,

  /// Explicación formal señalando la pizarra inteligente con puntero láser.
  explaining,

  /// Momento "¡Eureka!" con bombilla luminosa y destello en las gafas.
  eureka,

  /// Postura reflexiva con mano en la barbilla e interrogaciones flotantes.
  thinking,

  /// Alerta cómica con gafas inclinadas, gota de sudor y triángulo de aviso.
  warning,

  /// Pausa relajada sosteniendo una taza humeante de café.
  coffee,

  /// Celebración con brazos en alto, ojos felices y lluvia de confeti.
  celebrating,

  /// Reacción de asombro extremo con ondas expansivas y estrellas.
  mindBlown,

  /// Modo programador tecleando en portátil holográfico con símbolos `</>`.
  coding,

  /// Modo detective inspeccionando pistas con una lupa gigante.
  detective,

  /// Carcajada divertida con movimiento cómico y burbujas "JAJA".
  laughing,

  /// Expresión de sueño con cabeceo suave y burbujas "Zzz".
  sleepy,

  /// Pose heroica con capa ondeando y aura de energía eléctrica.
  superhero,

  /// Truco mágico agitando una varita luminosa con chispas hacia la pizarra.
  magic,

  /// Modo científico sosteniendo un matraz de laboratorio burbujeante.
  scientist,

  /// Estudio con ritmo llevando auriculares y notas musicales flotando.
  music,

  /// Modo contrarreloj sosteniendo un cronómetro vibrante y líneas de velocidad.
  stopwatch,

  /// Pose de victoria sosteniendo un trofeo dorado brillante.
  trophy,

  /// Concentración leyendo un libro abierto con ojos siguiendo las líneas.
  reading,

  /// ¡Despegue! Cohete animado subiendo con estela de fuego y estrellas.
  rocket;

  /// Identificador serializable usado en el campo `"animation"` del JSON.
  String get key => name;

  /// Etiqueta corta legible en español para chips y paneles de estado.
  String get label {
    switch (this) {
      case ProfessorAnimation.greeting:
        return 'Saludo';
      case ProfessorAnimation.explaining:
        return 'Explicando';
      case ProfessorAnimation.eureka:
        return '¡Eureka!';
      case ProfessorAnimation.thinking:
        return 'Pensando';
      case ProfessorAnimation.warning:
        return '¡Ojo al error!';
      case ProfessorAnimation.coffee:
        return 'Pausa café';
      case ProfessorAnimation.celebrating:
        return '¡Celebración!';
      case ProfessorAnimation.mindBlown:
        return '¡Mente explotada!';
      case ProfessorAnimation.coding:
        return 'Programando';
      case ProfessorAnimation.detective:
        return 'Detective';
      case ProfessorAnimation.laughing:
        return 'Carcajada';
      case ProfessorAnimation.sleepy:
        return 'Con sueño';
      case ProfessorAnimation.superhero:
        return 'Modo Héroe';
      case ProfessorAnimation.magic:
        return 'Truco mágico';
      case ProfessorAnimation.scientist:
        return 'Laboratorio';
      case ProfessorAnimation.music:
        return 'Con música';
      case ProfessorAnimation.stopwatch:
        return 'Contrarreloj';
      case ProfessorAnimation.trophy:
        return 'Campeón';
      case ProfessorAnimation.reading:
        return 'Leyendo';
      case ProfessorAnimation.rocket:
        return '¡Despegue!';
    }
  }

  /// Descripción breve de lo que hace el profesor en esta animación.
  String get shortHint {
    switch (this) {
      case ProfessorAnimation.greeting:
        return 'Saluda con entusiasmo, guiña el ojo y lanza destellos';
      case ProfessorAnimation.explaining:
        return 'Señala la pizarra inteligente con puntero láser';
      case ProfessorAnimation.eureka:
        return 'Bombilla brillante giratoria y destello anime en gafas';
      case ProfessorAnimation.thinking:
        return 'Mano en la barbilla e interrogaciones ? flotando';
      case ProfessorAnimation.warning:
        return 'Cara sorprendida cómica, gota de sudor y señal de alerta';
      case ProfessorAnimation.coffee:
        return 'Sostiene una taza humeante en modo consejo chill';
      case ProfessorAnimation.celebrating:
        return 'Salto feliz con brazos arriba y lluvia de confeti';
      case ProfessorAnimation.mindBlown:
        return 'Manos a la cabeza con ondas de choque y chispas cósmicas';
      case ProfessorAnimation.coding:
        return 'Teclea rápido en portátil holográfico con símbolos </>';
      case ProfessorAnimation.detective:
        return 'Observa con lupa gigante buscando pistas ocultas';
      case ProfessorAnimation.laughing:
        return 'Ríe a carcajadas con burbujas "JAJA" rebotando';
      case ProfessorAnimation.sleepy:
        return 'Cabecea despacio con burbujas "Zzz" flotando';
      case ProfessorAnimation.superhero:
        return 'Capa ondeante roja, pose épica y aura de energía';
      case ProfessorAnimation.magic:
        return 'Agita una varita luminosa lanzando estrellas mágicas';
      case ProfessorAnimation.scientist:
        return 'Sostiene un matraz verde neón con burbujas químicas';
      case ProfessorAnimation.music:
        return 'Auriculares puestos moviendo la cabeza con notas ♪ ♫';
      case ProfessorAnimation.stopwatch:
        return 'Cronómetro vibrando y líneas de velocidad alrededor';
      case ProfessorAnimation.trophy:
        return 'Levanta un trofeo dorado con destellos de victoria';
      case ProfessorAnimation.reading:
        return 'Lee un libro abierto siguiendo los párrafos con la vista';
      case ProfessorAnimation.rocket:
        return 'Lanza un cohete espacial con estela luminosa hacia arriba';
    }
  }

  /// Icono de Material asociado a cada estado emocional del profesor.
  IconData get icon {
    switch (this) {
      case ProfessorAnimation.greeting:
        return Icons.waving_hand_rounded;
      case ProfessorAnimation.explaining:
        return Icons.co_present_rounded;
      case ProfessorAnimation.eureka:
        return Icons.lightbulb_rounded;
      case ProfessorAnimation.thinking:
        return Icons.psychology_rounded;
      case ProfessorAnimation.warning:
        return Icons.warning_amber_rounded;
      case ProfessorAnimation.coffee:
        return Icons.coffee_rounded;
      case ProfessorAnimation.celebrating:
        return Icons.celebration_rounded;
      case ProfessorAnimation.mindBlown:
        return Icons.auto_awesome_rounded;
      case ProfessorAnimation.coding:
        return Icons.terminal_rounded;
      case ProfessorAnimation.detective:
        return Icons.search_rounded;
      case ProfessorAnimation.laughing:
        return Icons.sentiment_very_satisfied_rounded;
      case ProfessorAnimation.sleepy:
        return Icons.bedtime_rounded;
      case ProfessorAnimation.superhero:
        return Icons.bolt_rounded;
      case ProfessorAnimation.magic:
        return Icons.auto_fix_high_rounded;
      case ProfessorAnimation.scientist:
        return Icons.science_rounded;
      case ProfessorAnimation.music:
        return Icons.headphones_rounded;
      case ProfessorAnimation.stopwatch:
        return Icons.timer_rounded;
      case ProfessorAnimation.trophy:
        return Icons.emoji_events_rounded;
      case ProfessorAnimation.reading:
        return Icons.menu_book_rounded;
      case ProfessorAnimation.rocket:
        return Icons.rocket_launch_rounded;
    }
  }

  /// Color temático que tiñe el foco de luz, la pizarra y el borde del diálogo.
  Color get color {
    switch (this) {
      case ProfessorAnimation.greeting:
        return const Color(0xFF6C63FF);
      case ProfessorAnimation.explaining:
        return const Color(0xFF0284C7);
      case ProfessorAnimation.eureka:
        return const Color(0xFFF59E0B);
      case ProfessorAnimation.thinking:
        return const Color(0xFF7C3AED);
      case ProfessorAnimation.warning:
        return const Color(0xFFEF4444);
      case ProfessorAnimation.coffee:
        return const Color(0xFF0F766E);
      case ProfessorAnimation.celebrating:
        return const Color(0xFF10B981);
      case ProfessorAnimation.mindBlown:
        return const Color(0xFFEC4899);
      case ProfessorAnimation.coding:
        return const Color(0xFF06B6D4);
      case ProfessorAnimation.detective:
        return const Color(0xFFD97706);
      case ProfessorAnimation.laughing:
        return const Color(0xFFF97316);
      case ProfessorAnimation.sleepy:
        return const Color(0xFF6366F1);
      case ProfessorAnimation.superhero:
        return const Color(0xFFE11D48);
      case ProfessorAnimation.magic:
        return const Color(0xFFA855F7);
      case ProfessorAnimation.scientist:
        return const Color(0xFF22C55E);
      case ProfessorAnimation.music:
        return const Color(0xFF3B82F6);
      case ProfessorAnimation.stopwatch:
        return const Color(0xFFF43F5E);
      case ProfessorAnimation.trophy:
        return const Color(0xFFEAB308);
      case ProfessorAnimation.reading:
        return const Color(0xFF14B8A6);
      case ProfessorAnimation.rocket:
        return const Color(0xFF8B5CF6);
    }
  }

  /// Resuelve una animación a partir de su cadena en JSON (insensible a mayúsculas).
  /// Si el valor no coincide, devuelve [ProfessorAnimation.explaining].
  static ProfessorAnimation fromKey(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final anim in ProfessorAnimation.values) {
      if (anim.name.toLowerCase() == normalized) return anim;
    }
    return ProfessorAnimation.explaining;
  }
}

/// Representa un único diálogo secuencial que narra el profesor en una clase.
class ProfessorDialogue {
  /// Crea una instancia inmutable de [ProfessorDialogue].
  const ProfessorDialogue({
    required this.id,
    required this.animation,
    required this.text,
    this.boardTitle = '',
    this.speaker = '',
  });

  /// Identificador único del diálogo dentro de la lección.
  final String id;

  /// Animación de Flame que ejecutará el profesor mientras muestra este texto.
  final ProfessorAnimation animation;

  /// Mensaje principal que aparece con efecto máquina de escribir debajo del aula.
  final String text;

  /// Texto corto opcional proyectado en la pizarra inteligente del escenario.
  final String boardTitle;

  /// Nombre opcional del personaje que habla (si está vacío usa `professorName`).
  final String speaker;

  /// Construye un [ProfessorDialogue] a partir de un mapa JSON.
  factory ProfessorDialogue.fromJson(
    Map<String, dynamic> json, {
    int fallbackIndex = 0,
  }) {
    final rawId = json['id'];
    final id = rawId != null && rawId.toString().trim().isNotEmpty
        ? rawId.toString().trim()
        : 'dlg_${fallbackIndex + 1}';
    return ProfessorDialogue(
      id: id,
      animation: ProfessorAnimation.fromKey(json['animation']?.toString()),
      text: (json['text'] ?? '').toString().trim(),
      boardTitle: (json['boardTitle'] ?? '').toString().trim(),
      speaker: (json['speaker'] ?? '').toString().trim(),
    );
  }

  /// Serializa el diálogo al formato JSON portable de Memorix.
  Map<String, dynamic> toJson() {
    final numericId = int.tryParse(id);
    return {
      'id': numericId ?? id,
      'animation': animation.key,
      if (boardTitle.isNotEmpty) 'boardTitle': boardTitle,
      if (speaker.isNotEmpty) 'speaker': speaker,
      'text': text,
    };
  }

  /// Devuelve una copia modificada manteniendo inmutabilidad.
  ProfessorDialogue copyWith({
    String? id,
    ProfessorAnimation? animation,
    String? text,
    String? boardTitle,
    String? speaker,
  }) {
    return ProfessorDialogue(
      id: id ?? this.id,
      animation: animation ?? this.animation,
      text: text ?? this.text,
      boardTitle: boardTitle ?? this.boardTitle,
      speaker: speaker ?? this.speaker,
    );
  }
}

/// Representa una clase completa de la sección Escuela compuesta por
/// metadatos y una secuencia ordenada de [ProfessorDialogue].
class SchoolLesson {
  /// Crea una lección escolar vinculada a una temática (`categoryId`) y
  /// opcionalmente a un temario de tarjetas (`topicId`).
  const SchoolLesson({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.description,
    required this.dialogues,
    this.professorName = 'Prof. Memo',
    this.topicId,
    this.isCustom = false,
  });

  /// Identificador único de la lección.
  final String id;

  /// Identificador de la temática a la que pertenece esta lección.
  final String categoryId;

  /// Título visible de la clase.
  final String title;

  /// Descripción resumida de los objetivos de la explicación.
  final String description;

  /// Secuencia de diálogos que el alumno recorre con la flecha de continuar.
  final List<ProfessorDialogue> dialogues;

  /// Nombre mostrado en la placa del cuadrante de diálogo.
  final String professorName;

  /// Identificador opcional del `StudyTopic` relacionado para saltar a repaso/juegos.
  final String? topicId;

  /// Indica si la clase fue creada o importada localmente por el usuario.
  final bool isCustom;

  /// Exporta la clase al formato JSON portable (`metadata` + `dialogues`).
  Map<String, dynamic> toPortableJson() => {
        'metadata': {
          'title': title,
          'description': description,
          'professorName': professorName,
          if (topicId != null && topicId!.isNotEmpty) 'topicId': topicId,
        },
        'dialogues': dialogues.map((d) => d.toJson()).toList(),
      };

  /// Devuelve el JSON portable formateado con sangría de 2 espacios.
  String toPrettyPortableJson() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(toPortableJson());
  }

  /// Serializa la clase incluyendo metadatos internos para persistencia local.
  Map<String, dynamic> toStorageJson() => {
        'id': id,
        'categoryId': categoryId,
        'title': title,
        'description': description,
        'professorName': professorName,
        'topicId': topicId,
        'isCustom': isCustom,
        'dialogues': dialogues.map((d) => d.toJson()).toList(),
      };

  /// Reconstruye una [SchoolLesson] desde JSON almacenado o precargado.
  factory SchoolLesson.fromStorageJson(Map<String, dynamic> json) {
    final rawDialogues = json['dialogues'] as List<dynamic>? ?? [];
    final dialogues = <ProfessorDialogue>[];
    for (var i = 0; i < rawDialogues.length; i++) {
      final item = rawDialogues[i];
      if (item is Map<String, dynamic>) {
        dialogues.add(ProfessorDialogue.fromJson(item, fallbackIndex: i));
      }
    }
    return SchoolLesson(
      id: (json['id'] ?? '').toString(),
      categoryId: (json['categoryId'] ?? '').toString(),
      title: (json['title'] ?? 'Clase sin título').toString(),
      description: (json['description'] ?? '').toString(),
      professorName: (json['professorName'] ?? 'Prof. Memo').toString(),
      topicId: json['topicId']?.toString(),
      isCustom: json['isCustom'] == true,
      dialogues: dialogues,
    );
  }

  /// Devuelve una copia modificada de la lección.
  SchoolLesson copyWith({
    String? id,
    String? categoryId,
    String? title,
    String? description,
    List<ProfessorDialogue>? dialogues,
    String? professorName,
    String? topicId,
    bool? isCustom,
  }) {
    return SchoolLesson(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      title: title ?? this.title,
      description: description ?? this.description,
      dialogues: dialogues ?? this.dialogues,
      professorName: professorName ?? this.professorName,
      topicId: topicId ?? this.topicId,
      isCustom: isCustom ?? this.isCustom,
    );
  }
}
