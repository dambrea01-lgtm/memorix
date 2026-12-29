import 'dart:convert';
import 'package:flutter/material.dart';

enum ProfessorAnimation {
  greeting,
  explaining,
  eureka,
  thinking,
  warning,
  coffee,
  celebrating;

  String get key => name;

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
    }
  }

  String get shortHint {
    switch (this) {
      case ProfessorAnimation.greeting:
        return 'Saluda con entusiasmo y guiña el ojo';
      case ProfessorAnimation.explaining:
        return 'Señala la pizarra inteligente mientras habla';
      case ProfessorAnimation.eureka:
        return 'Bombilla brillante + destello en las gafas';
      case ProfessorAnimation.thinking:
        return 'Engranajes y signos ? flotando';
      case ProfessorAnimation.warning:
        return 'Cara sorprendida cómica + alerta rebotando';
      case ProfessorAnimation.coffee:
        return 'Taza humeante en modo consejo relajado';
      case ProfessorAnimation.celebrating:
        return 'Salto feliz con lluvia de confeti';
    }
  }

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
    }
  }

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
    }
  }

  static ProfessorAnimation fromKey(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final anim in ProfessorAnimation.values) {
      if (anim.name == normalized) return anim;
    }
    return ProfessorAnimation.explaining;
  }
}

class ProfessorDialogue {
  const ProfessorDialogue({
    required this.id,
    required this.animation,
    required this.text,
    this.boardTitle = '',
    this.speaker = '',
  });

  final String id;
  final ProfessorAnimation animation;
  final String text;
  final String boardTitle;
  final String speaker;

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

class SchoolLesson {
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

  final String id;
  final String categoryId;
  final String title;
  final String description;
  final List<ProfessorDialogue> dialogues;
  final String professorName;
  final String? topicId;
  final bool isCustom;

  Map<String, dynamic> toPortableJson() => {
        'metadata': {
          'title': title,
          'description': description,
          'professorName': professorName,
          if (topicId != null && topicId!.isNotEmpty) 'topicId': topicId,
        },
        'dialogues': dialogues.map((d) => d.toJson()).toList(),
      };

  String toPrettyPortableJson() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(toPortableJson());
  }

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
