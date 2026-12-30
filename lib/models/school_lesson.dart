/// Modelos de dominio y catálogo de 50 animaciones para la sección **Escuela**.
library;

import 'dart:convert';
import 'package:flutter/material.dart';

/// Catálogo de las **50 animaciones modernas y expresivas** del Profesor Memo
/// disponibles en el escenario de Flutter Flame de la sección Escuela
/// (incluyendo 5 animaciones especiales con **Memi** como ayudante en vivo).
///
/// Cada valor se serializa usando [key] dentro de los archivos JSON de lecciones
/// escolares (`starter_curriculum.json`, `school_lessons.json` o clases del usuario).
enum ProfessorAnimation {
  /// 1. Saludo entusiasta con mano levantada, guiño de ojo y destellos.
  greeting,

  /// 2. Explicación formal señalando la pizarra inteligente con puntero láser.
  explaining,

  /// 3. Momento "¡Eureka!" con bombilla luminosa y destello en las gafas.
  eureka,

  /// 4. Postura reflexiva con mano en la barbilla e interrogaciones flotantes.
  thinking,

  /// 5. Alerta cómica con gafas inclinadas, gota de sudor y triángulo de aviso.
  warning,

  /// 6. Pausa relajada sosteniendo una taza humeante de café.
  coffee,

  /// 7. Celebración con brazos en alto, ojos felices y lluvia de confeti.
  celebrating,

  /// 8. Reacción de asombro extremo con ondas expansivas y estrellas.
  mindBlown,

  /// 9. Modo programador tecleando en portátil holográfico con símbolos `</>`.
  coding,

  /// 10. Modo detective inspeccionando pistas con una lupa gigante.
  detective,

  /// 11. Carcajada divertida con movimiento cómico y burbujas "JAJA".
  laughing,

  /// 12. Expresión de sueño con cabeceo suave y burbujas "Zzz".
  sleepy,

  /// 13. Pose heroica con capa ondeando y aura de energía eléctrica.
  superhero,

  /// 14. Truco mágico agitando una varita luminosa con chispas hacia la pizarra.
  magic,

  /// 15. Modo científico sosteniendo un matraz de laboratorio burbujeante.
  scientist,

  /// 16. Estudio con ritmo llevando auriculares y notas musicales flotando.
  music,

  /// 17. Modo contrarreloj sosteniendo un cronómetro vibrante y líneas de velocidad.
  stopwatch,

  /// 18. Pose de victoria sosteniendo un trofeo dorado brillante.
  trophy,

  /// 19. Concentración leyendo un libro abierto con ojos siguiendo las líneas.
  reading,

  /// 20. ¡Despegue! Cohete animado subiendo con estela de fuego y estrellas.
  rocket,

  /// 21. Astrónomo observando constelaciones con telescopio dorado.
  telescope,

  /// 22. Astronauta con casco burbuja flotando en gravedad cero y anillo planetario.
  astronaut,

  /// 23. Botánico sosteniendo una maceta con brote verde creciendo animado.
  botanist,

  /// 24. Regando ideas con regadera azul que hace florecer una flor luminosa.
  watering,

  /// 25. Chef Memo con gorro blanco de cocina y sartén salteando ingredientes.
  chef,

  /// 26. Degustando un plato delicioso con cuchara y destellos aromáticos.
  tasting,

  /// 27. Modo Robot con visor cibernético horizontal escaneando datos binarios.
  robot,

  /// 28. Cazando bugs con red intentando atrapar un bicho pixelado inquieto.
  bugHunter,

  /// 29. Artista creativo con paleta de pintura y trazos arcoíris flotantes.
  painting,

  /// 30. Modo Zen levitando en calma con auras concéntricas relajantes.
  meditating,

  /// 31. Gimnasia mental levantando una mancuerna con energía cómica.
  exercising,

  /// 32. Fuegos artificiales estallando en colores detrás del aula.
  fireworks,

  /// 33. Explorador pirata con parche divertido y mapa del tesoro marcado con X.
  pirate,

  /// 34. Ninja del estudio con cinta roja ondeando y velocidad fulgurante.
  ninja,

  /// 35. Rey del temario luciendo una corona dorada resplandeciente.
  king,

  /// 36. Mago sabio con sombrero puntiagudo estrellado y runas flotando.
  wizard,

  /// 37. Fotografía mental sosteniendo una cámara con flash luminoso.
  photograph,

  /// 38. Anuncio importante con megáfono emitiendo ondas sonoras vibrantes.
  megaphone,

  /// 39. Guía explorador con brújula giratoria señalando el norte correcto.
  compass,

  /// 40. Malabares cómicos lanzando 3 tarjetas/bolas luminosas en arco.
  juggling,

  /// 41. Con Memi: la mascota cubo entra flotando y saluda junto al Profesor Memo.
  withMemiWave,

  /// 42. Con Memi: Memi proyecta un haz holográfico a la pizarra mientras el profesor explica.
  withMemiExplain,

  /// 43. Con Memi: el Profesor Memo y Memi celebran juntos con confeti y ojos felices.
  withMemiCelebrate,

  /// 44. Con Memi: Memi se ilumina en rojo coral con signo ? alertando de un error.
  withMemiAlert,

  /// 45. Con Memi: el profesor agita la varita y Memi orbita lanzando tarjetas mágicas.
  withMemiMagic,

  /// 46. Surfeando una ola digital azul con gafas de sol modernas.
  surfing,

  /// 47. DJ Memo mezclando en mesa luminosa con ondas musicales neón.
  dj,

  /// 48. ¡En la diana! Flecha luminosa acertando el centro de la diana.
  archery,

  /// 49. Reloj de arena brillante con granos dorados cayendo.
  hourglass,

  /// 50. ¡Graduado! Birrete académico volando al aire con diploma enrollado.
  graduation;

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
      case ProfessorAnimation.telescope:
        return 'Telescopio';
      case ProfessorAnimation.astronaut:
        return 'Astronauta';
      case ProfessorAnimation.botanist:
        return 'Botánico';
      case ProfessorAnimation.watering:
        return 'Regando ideas';
      case ProfessorAnimation.chef:
        return 'Chef Memo';
      case ProfessorAnimation.tasting:
        return '¡Delicioso!';
      case ProfessorAnimation.robot:
        return 'Modo Robot';
      case ProfessorAnimation.bugHunter:
        return 'Caza-bugs';
      case ProfessorAnimation.painting:
        return 'Artista';
      case ProfessorAnimation.meditating:
        return 'Modo Zen';
      case ProfessorAnimation.exercising:
        return 'Gimnasia';
      case ProfessorAnimation.fireworks:
        return 'Fuegos artif.';
      case ProfessorAnimation.pirate:
        return 'Pirata';
      case ProfessorAnimation.ninja:
        return 'Ninja';
      case ProfessorAnimation.king:
        return 'Rey sabio';
      case ProfessorAnimation.wizard:
        return 'Mago';
      case ProfessorAnimation.photograph:
        return 'Foto mental';
      case ProfessorAnimation.megaphone:
        return 'Megáfono';
      case ProfessorAnimation.compass:
        return 'Brújula';
      case ProfessorAnimation.juggling:
        return 'Malabares';
      case ProfessorAnimation.withMemiWave:
        return 'Con Memi: Saludo';
      case ProfessorAnimation.withMemiExplain:
        return 'Con Memi: Pizarra';
      case ProfessorAnimation.withMemiCelebrate:
        return 'Con Memi: Fiesta';
      case ProfessorAnimation.withMemiAlert:
        return 'Con Memi: ¡Ojo!';
      case ProfessorAnimation.withMemiMagic:
        return 'Con Memi: Magia';
      case ProfessorAnimation.surfing:
        return 'Surfeando';
      case ProfessorAnimation.dj:
        return 'DJ Memo';
      case ProfessorAnimation.archery:
        return '¡En la diana!';
      case ProfessorAnimation.hourglass:
        return 'Reloj arena';
      case ProfessorAnimation.graduation:
        return '¡Graduado!';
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
      case ProfessorAnimation.telescope:
        return 'Apunta un telescopio dorado hacia estrellas brillantes';
      case ProfessorAnimation.astronaut:
        return 'Casco espacial transparente flotando en gravedad cero';
      case ProfessorAnimation.botanist:
        return 'Cuida una maceta con brote verde que crece y hojas suaves';
      case ProfessorAnimation.watering:
        return 'Riega con gotas azules una flor que brota luminosa';
      case ProfessorAnimation.chef:
        return 'Gorro de chef alto salteando ingredientes en sartén';
      case ProfessorAnimation.tasting:
        return 'Saborea con cuchara y destellos aromáticos deliciosos';
      case ProfessorAnimation.robot:
        return 'Visor láser rojo escaneando y datos binarios 0101';
      case ProfessorAnimation.bugHunter:
        return 'Persigue con red un bug pixelado que revolotea';
      case ProfessorAnimation.painting:
        return 'Paleta de colores pintando trazos arcoíris en el aire';
      case ProfessorAnimation.meditating:
        return 'Levita sereno rodeado de auras concéntricas zen';
      case ProfessorAnimation.exercising:
        return 'Levanta una pesa con energía entrenando el cerebro';
      case ProfessorAnimation.fireworks:
        return 'Estallan fuegos artificiales de colores en el fondo';
      case ProfessorAnimation.pirate:
        return 'Parche cómico y mapa del tesoro buscando la X clave';
      case ProfessorAnimation.ninja:
        return 'Cinta roja ondeando con pose ágil y velocidad ninja';
      case ProfessorAnimation.king:
        return 'Corona dorada con rubíes brillando sobre la cabeza';
      case ProfessorAnimation.wizard:
        return 'Sombrero de mago estrellado invocando runas brillantes';
      case ProfessorAnimation.photograph:
        return 'Cámara con destello flash para fijar la foto mental';
      case ProfessorAnimation.megaphone:
        return 'Megáfono emitiendo ondas sonoras de aviso clave';
      case ProfessorAnimation.compass:
        return 'Brújula giratoria marcando el rumbo del aprendizaje';
      case ProfessorAnimation.juggling:
        return 'Hace malabares con 3 bolas luminosas de colores';
      case ProfessorAnimation.withMemiWave:
        return 'Memi aparece en el aula saludando junto al Profesor Memo';
      case ProfessorAnimation.withMemiExplain:
        return 'Memi proyecta un haz holográfico hacia la pizarra';
      case ProfessorAnimation.withMemiCelebrate:
        return 'El Profesor Memo y Memi festejan juntos con confeti';
      case ProfessorAnimation.withMemiAlert:
        return 'Memi avisa en rojo coral junto al profesor sorprendido';
      case ProfessorAnimation.withMemiMagic:
        return 'Memi orbita lanzando tarjetas doradas con la varita';
      case ProfessorAnimation.surfing:
        return 'Surfea una ola azul cibernética con gafas de sol';
      case ProfessorAnimation.dj:
        return 'Mezcla ritmo de estudio en una mesa DJ luminosa';
      case ProfessorAnimation.archery:
        return 'Acierta de lleno en el centro de una diana luminosa';
      case ProfessorAnimation.hourglass:
        return 'Sostiene un reloj de arena dorado con granos cayendo';
      case ProfessorAnimation.graduation:
        return 'Lanza el birrete académico con un diploma de honor';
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
      case ProfessorAnimation.telescope:
        return Icons.nights_stay_rounded;
      case ProfessorAnimation.astronaut:
        return Icons.public_rounded;
      case ProfessorAnimation.botanist:
        return Icons.eco_rounded;
      case ProfessorAnimation.watering:
        return Icons.water_drop_rounded;
      case ProfessorAnimation.chef:
        return Icons.restaurant_rounded;
      case ProfessorAnimation.tasting:
        return Icons.local_dining_rounded;
      case ProfessorAnimation.robot:
        return Icons.smart_toy_rounded;
      case ProfessorAnimation.bugHunter:
        return Icons.bug_report_rounded;
      case ProfessorAnimation.painting:
        return Icons.palette_rounded;
      case ProfessorAnimation.meditating:
        return Icons.self_improvement_rounded;
      case ProfessorAnimation.exercising:
        return Icons.fitness_center_rounded;
      case ProfessorAnimation.fireworks:
        return Icons.flare_rounded;
      case ProfessorAnimation.pirate:
        return Icons.sailing_rounded;
      case ProfessorAnimation.ninja:
        return Icons.flash_on_rounded;
      case ProfessorAnimation.king:
        return Icons.workspace_premium_rounded;
      case ProfessorAnimation.wizard:
        return Icons.stars_rounded;
      case ProfessorAnimation.photograph:
        return Icons.camera_alt_rounded;
      case ProfessorAnimation.megaphone:
        return Icons.campaign_rounded;
      case ProfessorAnimation.compass:
        return Icons.explore_rounded;
      case ProfessorAnimation.juggling:
        return Icons.bubble_chart_rounded;
      case ProfessorAnimation.withMemiWave:
        return Icons.smart_toy_rounded;
      case ProfessorAnimation.withMemiExplain:
        return Icons.cast_for_education_rounded;
      case ProfessorAnimation.withMemiCelebrate:
        return Icons.celebration_rounded;
      case ProfessorAnimation.withMemiAlert:
        return Icons.notification_important_rounded;
      case ProfessorAnimation.withMemiMagic:
        return Icons.auto_awesome_rounded;
      case ProfessorAnimation.surfing:
        return Icons.surfing_rounded;
      case ProfessorAnimation.dj:
        return Icons.album_rounded;
      case ProfessorAnimation.archery:
        return Icons.gps_fixed_rounded;
      case ProfessorAnimation.hourglass:
        return Icons.hourglass_bottom_rounded;
      case ProfessorAnimation.graduation:
        return Icons.school_rounded;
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
      case ProfessorAnimation.telescope:
        return const Color(0xFF4F46E5);
      case ProfessorAnimation.astronaut:
        return const Color(0xFF0EA5E9);
      case ProfessorAnimation.botanist:
        return const Color(0xFF16A34A);
      case ProfessorAnimation.watering:
        return const Color(0xFF06B6D4);
      case ProfessorAnimation.chef:
        return const Color(0xFFEA580C);
      case ProfessorAnimation.tasting:
        return const Color(0xFFF59E0B);
      case ProfessorAnimation.robot:
        return const Color(0xFF0891B2);
      case ProfessorAnimation.bugHunter:
        return const Color(0xFFDC2626);
      case ProfessorAnimation.painting:
        return const Color(0xFFDB2777);
      case ProfessorAnimation.meditating:
        return const Color(0xFF9333EA);
      case ProfessorAnimation.exercising:
        return const Color(0xFF059669);
      case ProfessorAnimation.fireworks:
        return const Color(0xFFE11D48);
      case ProfessorAnimation.pirate:
        return const Color(0xFFB45309);
      case ProfessorAnimation.ninja:
        return const Color(0xFF334155);
      case ProfessorAnimation.king:
        return const Color(0xFFCA8A04);
      case ProfessorAnimation.wizard:
        return const Color(0xFF6D28D9);
      case ProfessorAnimation.photograph:
        return const Color(0xFF2563EB);
      case ProfessorAnimation.megaphone:
        return const Color(0xFFEF4444);
      case ProfessorAnimation.compass:
        return const Color(0xFF0D9488);
      case ProfessorAnimation.juggling:
        return const Color(0xFFEC4899);
      case ProfessorAnimation.withMemiWave:
        return const Color(0xFF6C63FF);
      case ProfessorAnimation.withMemiExplain:
        return const Color(0xFF0EA5E9);
      case ProfessorAnimation.withMemiCelebrate:
        return const Color(0xFF10B981);
      case ProfessorAnimation.withMemiAlert:
        return const Color(0xFFF43F5E);
      case ProfessorAnimation.withMemiMagic:
        return const Color(0xFFA855F7);
      case ProfessorAnimation.surfing:
        return const Color(0xFF0284C7);
      case ProfessorAnimation.dj:
        return const Color(0xFF7C3AED);
      case ProfessorAnimation.archery:
        return const Color(0xFFEF4444);
      case ProfessorAnimation.hourglass:
        return const Color(0xFFD97706);
      case ProfessorAnimation.graduation:
        return const Color(0xFF4F46E5);
    }
  }

  /// Resuelve una animación a partir de su cadena en JSON (insensible a mayúsculas).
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
  /// Crea una lección escolar vinculada a una asignatura (`categoryId`) y
  /// opcionalmente a un tema de tarjetas (`topicId`).
  const SchoolLesson({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.description,
    required this.dialogues,
    this.professorName = 'Profesor Memo',
    this.topicId,
    this.isCustom = false,
  });

  /// Identificador único de la lección.
  final String id;

  /// Identificador de la asignatura a la que pertenece esta lección.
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
      professorName: (json['professorName'] ?? 'Profesor Memo').toString(),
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
