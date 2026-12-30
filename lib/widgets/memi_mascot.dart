/// Mascota creativa animada de **Memorix**: **Memi**, un cubo-tarjetero holográfico.
///
/// Memi no es un animal, sino un simpático cubo inteligente flotante con visor
/// LED expresivo, antena luminosa de ideas y mini tarjetas orbitando que cambia
/// de animación y accesorio según la sección de la app donde te encuentres.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Estados animados de la mascota **Memi** adaptados a cada sección de la app.
enum MemiMood {
  /// Inicio de sesión: saluda con su mano flotante y lanza chispitas de bienvenida.
  welcoming,

  /// Sección Tarjetas: observa una mini flashcard luminosa orbitando.
  studying,

  /// Sección Escuela: lleva un mini birrete académico y asiente entusiasmada.
  listening,

  /// Sección Juegos: lleva visor arcade luminoso y rebota con energía.
  gaming,

  /// Sección Crear: sostiene un lápiz creativo luminoso con chispas.
  creating,

  /// Sección Perfil: luce una estrella dorada flotando y ojos felices `^ ^`.
  proud,

  /// Aviso sin tarjetas: expresión curiosa con signo `?` animando a crear un tema.
  emptyAlert;

  /// Color principal asociado al humor actual de Memi.
  Color get accentColor {
    switch (this) {
      case MemiMood.welcoming:
        return const Color(0xFF6C63FF);
      case MemiMood.studying:
        return const Color(0xFF0284C7);
      case MemiMood.listening:
        return const Color(0xFF7C3AED);
      case MemiMood.gaming:
        return const Color(0xFF10B981);
      case MemiMood.creating:
        return const Color(0xFFF59E0B);
      case MemiMood.proud:
        return const Color(0xFFEAB308);
      case MemiMood.emptyAlert:
        return const Color(0xFFF43F5E);
    }
  }

  /// Frase graciosa breve cuando el usuario toca a Memi.
  String get tapQuip {
    switch (this) {
      case MemiMood.welcoming:
        return '¡Hola! Soy Memi, tu cubo de memoria personal.';
      case MemiMood.studying:
        return '¡Voltea una tarjeta y pon a trabajar esas neuronas!';
      case MemiMood.listening:
        return '¡Shhh! El Profesor Memo va a soltar un truco bueno.';
      case MemiMood.gaming:
        return '¡Modo arcade ON! ¿Superamos tu récord hoy?';
      case MemiMood.creating:
        return '¡Diseñemos tarjetas épicas sin tocar código (o con JSON)!';
      case MemiMood.proud:
        return '¡Menudo progreso llevas! Sigue subiendo de nivel.';
      case MemiMood.emptyAlert:
        return 'Necesito al menos un temario con tarjetas para jugar contigo.';
    }
  }
}

/// Widget vectorial animado de la mascota **Memi** (cubo holográfico viviente).
///
/// Responde al toque con un pequeño salto elástico y cambia su accesorio y
/// expresión LED según [mood].
class MemiMascot extends StatefulWidget {
  /// Crea a Memi con el [mood] de la sección actual y tamaño [size].
  const MemiMascot({
    super.key,
    required this.mood,
    this.size = 64,
    this.onTap,
  });

  /// Estado emocional y accesorio que lucirá Memi.
  final MemiMood mood;

  /// Tamaño cuadrado del lienzo de la mascota.
  final double size;

  /// Callback opcional al tocar a Memi.
  final VoidCallback? onTap;

  @override
  State<MemiMascot> createState() => _MemiMascotState();
}

/// Estado de [MemiMascot] encargado del bucle continuo de flotación y el salto al tocar.
class _MemiMascotState extends State<MemiMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _hopBoost = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Dispara una reacción alegre al tocar la mascota.
  void _handleTap() {
    setState(() => _hopBoost = 1.0);
    Future<void>.delayed(const Duration(milliseconds: 320), () {
      if (mounted) setState(() => _hopBoost = 0.0);
    });
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      child: AnimatedScale(
        scale: _hopBoost > 0 ? 1.14 : 1.0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _MemiPainter(
                  phase: _controller.value * math.pi * 2,
                  mood: widget.mood,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Pintor procedural 60 FPS de **Memi**, la mascota cubo-tarjetero de Memorix.
class _MemiPainter extends CustomPainter {
  const _MemiPainter({
    required this.phase,
    required this.mood,
  });

  final double phase;
  final MemiMood mood;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final accent = mood.accentColor;

    // Flotación vertical suave adaptada al humor (más rápida en juegos).
    final speedMul = mood == MemiMood.gaming ? 2.0 : 1.0;
    final floatY = math.sin(phase * speedMul) * (h * 0.055);
    final tilt = math.sin(phase) * 0.06;

    // Sombra elíptica inferior que se contrae cuando Memi sube.
    final shadowScale = 1.0 - (floatY / (h * 0.25)).clamp(-0.2, 0.2);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.91),
        width: w * 0.48 * shadowScale,
        height: h * 0.09,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.16),
    );

    canvas.save();
    canvas.translate(w * 0.5, h * 0.52 + floatY);
    canvas.rotate(tilt);

    // Antena brillante superior con bombillita de ideas.
    final antennaTop = Offset(math.sin(phase * 2) * w * 0.03, -h * 0.36);
    canvas.drawLine(
      Offset(0, -h * 0.22),
      antennaTop,
      Paint()
        ..color = accent
        ..strokeWidth = w * 0.045
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      antennaTop,
      w * 0.085,
      Paint()
        ..color = accent.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(
      antennaTop,
      w * 0.055,
      Paint()..color = const Color(0xFFFDE047),
    );

    // Cuerpo cúbico holográfico redondeado.
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w * 0.62, height: h * 0.52),
      Radius.circular(w * 0.16),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent,
            Color.lerp(accent, const Color(0xFF1E1B4B), 0.38)!,
          ],
        ).createShader(bodyRect.outerRect),
    );

    // Borde luminoso del cubo.
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.03
        ..color = Colors.white.withValues(alpha: 0.55),
    );

    // Visor frontal LED oscuro donde aparecen ojos y sonrisa.
    final visorRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(0, h * 0.01),
        width: w * 0.48,
        height: h * 0.34,
      ),
      Radius.circular(w * 0.10),
    );
    canvas.drawRRect(visorRect, Paint()..color = const Color(0xFF0F172A));

    // Ojos LED expresivos según el mood.
    final ledColor = mood == MemiMood.emptyAlert
        ? const Color(0xFFFB7185)
        : const Color(0xFF38BDF8);
    final ledPaint = Paint()..color = ledColor;
    final ledStroke = Paint()
      ..color = ledColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.042
      ..strokeCap = StrokeCap.round;

    final isBlinking = math.sin(phase * 1.5) > 0.94;

    if (mood == MemiMood.proud || mood == MemiMood.gaming) {
      // Ojos felices ^ ^ o visor arcade.
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(-w * 0.10, -h * 0.01),
          width: w * 0.12,
          height: h * 0.09,
        ),
        math.pi,
        math.pi,
        false,
        ledStroke,
      );
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(w * 0.10, -h * 0.01),
          width: w * 0.12,
          height: h * 0.09,
        ),
        math.pi,
        math.pi,
        false,
        ledStroke,
      );
    } else if (isBlinking) {
      canvas.drawLine(
        Offset(-w * 0.15, -h * 0.01),
        Offset(-w * 0.05, -h * 0.01),
        ledStroke,
      );
      canvas.drawLine(
        Offset(w * 0.05, -h * 0.01),
        Offset(w * 0.15, -h * 0.01),
        ledStroke,
      );
    } else {
      final lookShift =
          mood == MemiMood.studying ? math.sin(phase * 2) * w * 0.03 : 0.0;
      canvas.drawCircle(
        Offset(-w * 0.10 + lookShift, -h * 0.02),
        w * 0.048,
        ledPaint,
      );
      canvas.drawCircle(
        Offset(w * 0.10 + lookShift, -h * 0.02),
        w * 0.048,
        ledPaint,
      );
    }

    // Sonrisa LED (o boquita 'o' pensativa en emptyAlert).
    if (mood == MemiMood.emptyAlert) {
      canvas.drawCircle(Offset(0, h * 0.09), w * 0.035, ledStroke);
    } else {
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(0, h * 0.06),
          width: w * 0.16,
          height: h * 0.10,
        ),
        0.15,
        math.pi - 0.3,
        false,
        ledStroke,
      );
    }

    // Mejillas pixel rosadas.
    final cheek = Paint()..color = const Color(0xFFF472B6).withValues(alpha: 0.45);
    canvas.drawCircle(Offset(-w * 0.17, h * 0.07), w * 0.032, cheek);
    canvas.drawCircle(Offset(w * 0.17, h * 0.07), w * 0.032, cheek);

    // Accesorios flotantes distintivos de cada sección.
    _drawSectionAccessory(canvas, w, h);

    canvas.restore();
  }

  /// Dibuja el accesorio temático que identifica la sección actual de la app.
  void _drawSectionAccessory(Canvas canvas, double w, double h) {
    switch (mood) {
      case MemiMood.welcoming:
        // Mini mano geométrica saludando a la derecha.
        final wave = math.sin(phase * 4) * h * 0.06;
        canvas.drawCircle(
          Offset(w * 0.39, -h * 0.04 + wave),
          w * 0.07,
          Paint()..color = const Color(0xFFFDE047),
        );
        break;
      case MemiMood.studying:
        // Mini tarjetita brillante orbitando a la derecha.
        final cardY = math.cos(phase * 2) * h * 0.06;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(w * 0.40, cardY),
              width: w * 0.16,
              height: h * 0.21,
            ),
            Radius.circular(w * 0.04),
          ),
          Paint()..color = Colors.white,
        );
        break;
      case MemiMood.listening:
        // Mini birrete académico flotando encima.
        final cap = Path()
          ..moveTo(0, -h * 0.34)
          ..lineTo(w * 0.24, -h * 0.26)
          ..lineTo(0, -h * 0.18)
          ..lineTo(-w * 0.24, -h * 0.26)
          ..close();
        canvas.drawPath(cap, Paint()..color = const Color(0xFF0F172A));
        break;
      case MemiMood.gaming:
        // Destellos arcade a ambos lados.
        final pulse = (0.5 + 0.5 * math.sin(phase * 4)) * w * 0.05;
        canvas.drawCircle(
          Offset(-w * 0.39, 0),
          w * 0.04 + pulse * 0.5,
          Paint()..color = const Color(0xFF34D399),
        );
        canvas.drawCircle(
          Offset(w * 0.39, 0),
          w * 0.04 + pulse * 0.5,
          Paint()..color = const Color(0xFF38BDF8),
        );
        break;
      case MemiMood.creating:
        // Lápiz luminoso inclinado a la derecha.
        canvas.drawLine(
          Offset(w * 0.33, h * 0.12),
          Offset(w * 0.44, -h * 0.16),
          Paint()
            ..color = const Color(0xFFFDE047)
            ..strokeWidth = w * 0.065
            ..strokeCap = StrokeCap.round,
        );
        break;
      case MemiMood.proud:
        // Estrella dorada flotando arriba a la derecha.
        canvas.drawCircle(
          Offset(w * 0.34, -h * 0.28),
          w * 0.075,
          Paint()..color = const Color(0xFFFACC15),
        );
        break;
      case MemiMood.emptyAlert:
        // Punto de interrogación flotante.
        final tp = TextPainter(
          text: TextSpan(
            text: '?',
            style: TextStyle(
              color: const Color(0xFFF43F5E),
              fontSize: w * 0.26,
              fontWeight: FontWeight.w900,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(w * 0.30, -h * 0.34));
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _MemiPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.mood != mood;
}

/// Banda compacta y anti-desbordamiento que muestra a **Memi** animada con un
/// mensaje contextual para cada sección de la app.
class MemiCompanionBar extends StatefulWidget {
  /// Crea la barra acompañante de Memi con su [mood] y [message].
  const MemiCompanionBar({
    super.key,
    required this.mood,
    required this.message,
    this.darkSurface = false,
  });

  /// Humor/animación de la mascota para esta sección.
  final MemiMood mood;

  /// Mensaje principal mostrado junto a Memi.
  final String message;

  /// Si es `true`, adapta colores para fondos oscuros.
  final bool darkSurface;

  @override
  State<MemiCompanionBar> createState() => _MemiCompanionBarState();
}

class _MemiCompanionBarState extends State<MemiCompanionBar> {
  bool _showingQuip = false;

  @override
  Widget build(BuildContext context) {
    final accent = widget.mood.accentColor;
    final textToShow = _showingQuip ? widget.mood.tapQuip : widget.message;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: widget.darkSurface
            ? Colors.white.withValues(alpha: 0.08)
            : accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent.withValues(alpha: widget.darkSurface ? 0.4 : 0.24),
        ),
      ),
      child: Row(
        children: [
          MemiMascot(
            mood: widget.mood,
            size: 52,
            onTap: () => setState(() => _showingQuip = !_showingQuip),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Memi · Tu compañera de estudio',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: accent,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  textToShow,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: widget.darkSurface
                        ? Colors.white
                        : const Color(0xFF172033),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
