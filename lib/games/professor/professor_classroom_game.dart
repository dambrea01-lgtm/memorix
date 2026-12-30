/// Motor gráfico de aula en **Flutter Flame** con las 50 animaciones del Profesor Memo
/// (incluyendo 5 animaciones especiales con la mascota **Memi** en el escenario).
library;

import 'dart:math' as math;
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../models/school_lesson.dart';

/// Partícula de confeti/chispa gestionada en el bucle de actualización de Flame.
class _ConfettiParticle {
  _ConfettiParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.rotation,
    required this.vRot,
    required this.color,
    required this.size,
  });

  double x;
  double y;
  double vx;
  double vy;
  double rotation;
  double vRot;
  Color color;
  double size;
}

/// Punto luminoso ambiental que flota suavemente en el fondo del aula.
class _AmbientSparkle {
  _AmbientSparkle({
    required this.rx,
    required this.ry,
    required this.radius,
    required this.speed,
    required this.phase,
  });

  final double rx;
  final double ry;
  final double radius;
  final double speed;
  final double phase;
}

/// Escenario interactivo de aula desarrollado con **Flutter Flame**.
///
/// Dibuja de forma vectorial (sin pérdida de nitidez a cualquier resolución):
/// - Un fondo atmosférico con foco de luz que cambia según el estado actual.
/// - Una pizarra inteligente dinámica con el concepto clave (`_boardTitle`)
///   y barras de ecualizador sincronizadas mientras el profesor habla.
/// - Al personaje **Profesor Memo** con parpadeo natural, boca sincronizada con
///   el texto y **20 animaciones únicas** definidas en [ProfessorAnimation].
/// - Efectos de partículas y accesorios (lupa, portátil, varita, cohete,
///   trofeo, capa heroica, matraz químico, auriculares, cronómetro, libro, etc.).
class ProfessorClassroomGame extends FlameGame with TapCallbacks {
  /// Inicializa el aula con un estado de animación, título de pizarra y color.
  ProfessorClassroomGame({
    ProfessorAnimation initialMood = ProfessorAnimation.greeting,
    String initialBoardTitle = 'MEMORIX ESCUELA',
    Color accentColor = const Color(0xFF6C63FF),
  })  : _mood = initialMood,
        _boardTitle = initialBoardTitle,
        _accentColor = accentColor {
    // Inicializamos los destellos síncronamente para renderizar desde el primer frame.
    _sparkles = List.generate(
      16,
      (i) => _AmbientSparkle(
        rx: (i * 0.071 + 0.04) % 0.94,
        ry: (i * 0.133 + 0.08) % 0.72,
        radius: 2.0 + (i % 4) * 1.1,
        speed: 0.7 + (i % 3) * 0.45,
        phase: i * 1.1,
      ),
    );
  }

  ProfessorAnimation _mood;
  String _boardTitle;
  Color _accentColor;
  bool _isTalking = true;

  // Relojes internos de animación (segundos acumulados).
  double _time = 0;
  double _moodTime = 0;
  double _blinkTimer = 0;
  bool _isBlinking = false;
  double _tapBounce = 0;

  final math.Random _rng = math.Random();
  final List<_ConfettiParticle> _confetti = [];
  late final List<_AmbientSparkle> _sparkles;

  @override
  Color backgroundColor() => const Color(0xFF0F172A);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _triggerMoodBurst(_mood);
  }

  /// Actualiza la animación activa del profesor, el texto en la pizarra y
  /// si la boca debe moverse al ritmo del efecto máquina de escribir.
  void updateState({
    required ProfessorAnimation mood,
    required String boardTitle,
    required bool isTalking,
    Color? accentColor,
  }) {
    final moodChanged = mood != _mood;
    _mood = mood;
    _boardTitle =
        boardTitle.trim().isEmpty ? 'MEMORIX ESCUELA' : boardTitle.trim();
    _isTalking = isTalking;
    if (accentColor != null) {
      _accentColor = accentColor;
    }
    if (moodChanged) {
      _moodTime = 0;
      _tapBounce = 1.0;
      _triggerMoodBurst(mood);
    }
  }

  /// Activa o detiene la animación de habla (boca y ecualizador de la pizarra).
  void setTalking(bool talking) {
    _isTalking = talking;
  }

  /// Lanza partículas iniciales al entrar en estados especialmente festivos.
  void _triggerMoodBurst(ProfessorAnimation mood) {
    if (mood == ProfessorAnimation.celebrating ||
        mood == ProfessorAnimation.trophy ||
        mood == ProfessorAnimation.fireworks ||
        mood == ProfessorAnimation.king ||
        mood == ProfessorAnimation.withMemiCelebrate ||
        mood == ProfessorAnimation.graduation) {
      _spawnBurst(count: 42);
    } else if (mood == ProfessorAnimation.eureka ||
        mood == ProfessorAnimation.greeting ||
        mood == ProfessorAnimation.magic ||
        mood == ProfessorAnimation.mindBlown ||
        mood == ProfessorAnimation.rocket ||
        mood == ProfessorAnimation.wizard ||
        mood == ProfessorAnimation.photograph ||
        mood == ProfessorAnimation.withMemiWave ||
        mood == ProfessorAnimation.withMemiMagic) {
      _spawnBurst(count: 20);
    }
  }

  /// Al tocar el lienzo, el profesor da un salto gracioso y lanza chispas.
  @override
  void onTapDown(TapDownEvent event) {
    super.onTapDown(event);
    _tapBounce = 1.0;
    _spawnBurst(
      count: 14,
      originX: event.localPosition.x,
      originY: event.localPosition.y,
    );
  }

  /// Genera una ráfaga de partículas coloridas con física básica de gravedad.
  void _spawnBurst({int count = 20, double? originX, double? originY}) {
    final w = size.x > 0 ? size.x : 600.0;
    final h = size.y > 0 ? size.y : 300.0;
    final ox = originX ?? w * 0.27;
    final oy = originY ?? h * 0.44;
    const palette = [
      Color(0xFF6C63FF),
      Color(0xFF34D399),
      Color(0xFFFBBF24),
      Color(0xFF38BDF8),
      Color(0xFFF472B6),
      Color(0xFFA855F7),
      Color(0xFFFFFFFF),
    ];
    for (var i = 0; i < count; i++) {
      final angle = -math.pi * _rng.nextDouble();
      final speed = 75 + _rng.nextDouble() * 175;
      _confetti.add(
        _ConfettiParticle(
          x: ox + (_rng.nextDouble() - 0.5) * 32,
          y: oy + (_rng.nextDouble() - 0.5) * 20,
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed - 45,
          rotation: _rng.nextDouble() * math.pi * 2,
          vRot: (_rng.nextDouble() - 0.5) * 8,
          color: palette[_rng.nextInt(palette.length)],
          size: 4 + _rng.nextDouble() * 5,
        ),
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Limitamos dt para evitar saltos bruscos si la pestaña pierde foco.
    final clampedDt = dt.clamp(0.0, 0.05);
    _time += clampedDt;
    _moodTime += clampedDt;

    if (_tapBounce > 0) {
      _tapBounce = (_tapBounce - clampedDt * 3.2).clamp(0.0, 1.0);
    }

    // Parpadeo natural cada ~3.1 segundos.
    _blinkTimer += clampedDt;
    if (!_isBlinking && _blinkTimer > 3.1) {
      _isBlinking = true;
      _blinkTimer = 0;
    } else if (_isBlinking && _blinkTimer > 0.14) {
      _isBlinking = false;
      _blinkTimer = 0;
    }

    // Lluvia continua de confeti en celebraciones, trofeo, fuegos y fiesta con Memi.
    if ((_mood == ProfessorAnimation.celebrating ||
            _mood == ProfessorAnimation.trophy ||
            _mood == ProfessorAnimation.fireworks ||
            _mood == ProfessorAnimation.withMemiCelebrate ||
            _mood == ProfessorAnimation.graduation) &&
        _confetti.length < 44 &&
        _rng.nextDouble() < 0.28) {
      final w = size.x > 0 ? size.x : 600.0;
      _spawnBurst(
        count: 3,
        originX: w * (0.14 + _rng.nextDouble() * 0.72),
        originY: 16,
      );
    }

    // Actualización cinemática de partículas.
    for (final p in _confetti) {
      p.x += p.vx * clampedDt;
      p.y += p.vy * clampedDt;
      p.vy += 260 * clampedDt;
      p.vx *= 0.99;
      p.rotation += p.vRot * clampedDt;
    }
    final maxH = size.y > 0 ? size.y + 30 : 400.0;
    _confetti.removeWhere((p) => p.y > maxH);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;
    if (w <= 0 || h <= 0) return;

    _drawBackdrop(canvas, w, h);
    _drawSmartboard(canvas, w, h);
    _drawDesk(canvas, w, h);
    _drawProfessor(canvas, w, h);
    _drawMoodEffects(canvas, w, h);
    _drawConfetti(canvas);
  }

  /// Dibuja el degradado nocturno moderno del aula y el foco de luz del estado.
  void _drawBackdrop(Canvas canvas, double w, double h) {
    final bgRect = Rect.fromLTWH(0, 0, w, h);
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF0F172A),
          Color.lerp(const Color(0xFF1E1B4B), _mood.color, 0.24)!,
          const Color(0xFF111827),
        ],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    // Foco radial detrás del profesor.
    final spotlightCenter = Offset(w * 0.27, h * 0.56);
    final spotlightPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          _mood.color.withValues(alpha: 0.3),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: spotlightCenter, radius: h * 0.72));
    canvas.drawCircle(spotlightCenter, h * 0.72, spotlightPaint);

    // Líneas de velocidad dinámicas en modo contrarreloj o superhéroe.
    if (_mood == ProfessorAnimation.stopwatch ||
        _mood == ProfessorAnimation.superhero) {
      final linePaint = Paint()
        ..color = _mood.color.withValues(alpha: 0.16)
        ..strokeWidth = 2;
      for (var i = 0; i < 6; i++) {
        final y = h * (0.14 + i * 0.11);
        final xStart = ((_time * 320 + i * 110) % (w + 160)) - 160;
        canvas.drawLine(Offset(xStart, y), Offset(xStart + 90, y), linePaint);
      }
    }

    // Destellos flotantes ambientales.
    for (final s in _sparkles) {
      final yOffset = math.sin(_time * s.speed + s.phase) * 8;
      final alpha = 0.14 +
          0.2 * (0.5 + 0.5 * math.sin(_time * s.speed * 1.4 + s.phase));
      final p = Paint()..color = Colors.white.withValues(alpha: alpha);
      canvas.drawCircle(Offset(w * s.rx, h * s.ry + yOffset), s.radius, p);
    }
  }

  /// Dibuja la pizarra inteligente derecha con el título activo y ondas de voz.
  void _drawSmartboard(Canvas canvas, double w, double h) {
    final isCompact = w < 460;
    final boardLeft = isCompact ? w * 0.44 : w * 0.46;
    final boardRight = w - 22;
    final boardTop = h * 0.11;
    final boardBottom = h * 0.72;
    if (boardRight - boardLeft < 110) return;

    final boardRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(boardLeft, boardTop, boardRight, boardBottom),
      const Radius.circular(18),
    );

    // Resplandor exterior reactivo al color de la animación.
    canvas.drawRRect(
      boardRect,
      Paint()
        ..color = _mood.color.withValues(alpha: 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // Fondo oscuro estilo pantalla inteligente.
    canvas.drawRRect(
      boardRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF17253B), Color(0xFF0E1729)],
        ).createShader(boardRect.outerRect),
    );

    // Cuadrícula sutil de pizarra.
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..strokeWidth = 1;
    const step = 22.0;
    for (var x = boardLeft + step; x < boardRight; x += step) {
      canvas.drawLine(
        Offset(x, boardTop + 8),
        Offset(x, boardBottom - 8),
        gridPaint,
      );
    }
    for (var y = boardTop + step; y < boardBottom; y += step) {
      canvas.drawLine(
        Offset(boardLeft + 8, y),
        Offset(boardRight - 8, y),
        gridPaint,
      );
    }

    // Marco luminoso.
    canvas.drawRRect(
      boardRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = _mood.color.withValues(alpha: 0.65),
    );

    // Tres puntos decorativos estilo ventana moderna.
    const dotColors = [Color(0xFFEF4444), Color(0xFFF59E0B), Color(0xFF10B981)];
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(boardLeft + 18 + i * 13, boardTop + 16),
        3.5,
        Paint()..color = dotColors[i].withValues(alpha: 0.85),
      );
    }

    // Ecualizador de audio en la parte inferior de la pizarra.
    final barCount = ((boardRight - boardLeft - 40) / 14).floor().clamp(6, 18);
    final barBaseY = boardBottom - 16;
    for (var i = 0; i < barCount; i++) {
      final isMusicOrTalking = _isTalking || _mood == ProfessorAnimation.music;
      final amp = isMusicOrTalking
          ? (0.35 + 0.65 * (0.5 + 0.5 * math.sin(_time * 9 + i * 0.7)))
          : (0.18 + 0.14 * (0.5 + 0.5 * math.sin(_time * 2 + i * 0.5)));
      final barH = 6 + amp * 16;
      final bx = boardLeft + 20 + i * 14.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(bx, barBaseY - barH, 6, barH),
          const Radius.circular(3),
        ),
        Paint()..color = _mood.color.withValues(alpha: 0.55),
      );
    }

    // Texto principal proyectado en la pizarra.
    final tp = TextPainter(
      text: TextSpan(
        text: _boardTitle,
        style: TextStyle(
          color: Colors.white,
          fontSize: isCompact ? 13.5 : 17.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          height: 1.3,
        ),
      ),
      textAlign: TextAlign.center,
      maxLines: 3,
      ellipsis: '...',
      textDirection: TextDirection.ltr,
    );
    final maxTextW = (boardRight - boardLeft - 28).clamp(60.0, 480.0);
    tp.layout(maxWidth: maxTextW);
    tp.paint(
      canvas,
      Offset(
        boardLeft + (boardRight - boardLeft - tp.width) / 2,
        boardTop + (boardBottom - boardTop - tp.height) / 2 - 6,
      ),
    );

    // Puntero láser animado en modo explicando.
    if (_mood == ProfessorAnimation.explaining) {
      final lx = boardLeft +
          (boardRight - boardLeft) *
              (0.28 + 0.44 * (0.5 + 0.5 * math.sin(_time * 2.4)));
      final ly = boardTop +
          (boardBottom - boardTop) * (0.38 + 0.22 * math.cos(_time * 3.1));
      canvas.drawCircle(
        Offset(lx, ly),
        9,
        Paint()
          ..color = const Color(0xFF38BDF8).withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(
        Offset(lx, ly),
        3.8,
        Paint()..color = const Color(0xFF7DD3FC),
      );
    }

    // Estela de estrellas mágicas sobre la pizarra en modo magia.
    if (_mood == ProfessorAnimation.magic) {
      for (var i = 0; i < 4; i++) {
        final phase = (_time * 1.6 + i * 0.25) % 1.0;
        final mx = boardLeft + (boardRight - boardLeft) * phase;
        final my = boardTop +
            (boardBottom - boardTop) * (0.5 + 0.22 * math.sin(phase * 8));
        canvas.drawCircle(
          Offset(mx, my),
          4.5 * (1 - phase * 0.3),
          Paint()..color = const Color(0xFFE879F9).withValues(alpha: 1 - phase),
        );
      }
    }
  }

  /// Dibuja el escritorio del profesor en primer plano y una pila de libros.
  void _drawDesk(Canvas canvas, double w, double h) {
    final deskY = h * 0.80;
    final deskRect = Rect.fromLTWH(0, deskY, w, h - deskY);
    canvas.drawRect(
      deskRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
        ).createShader(deskRect),
    );

    canvas.drawRect(
      Rect.fromLTWH(0, deskY, w, 3),
      Paint()..color = _accentColor.withValues(alpha: 0.45),
    );

    // Mini pila decorativa de libros en el borde derecho.
    final bx = w - 82;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bx, deskY - 12, 54, 12),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF38BDF8),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bx + 5, deskY - 22, 46, 10),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFF59E0B),
    );
  }

  /// Dibuja el cuerpo, accesorios y cabeza animada del Profesor Memo según [_mood].
  void _drawProfessor(Canvas canvas, double w, double h) {
    final scale = (h / 270).clamp(0.68, 1.25);
    final baseX = w < 460 ? w * 0.24 : w * 0.26;
    final deskY = h * 0.80;

    // Cinemática corporal adaptada a cada una de las 20 animaciones.
    double bounceY = math.sin(_time * 3.0) * 3.5;
    double headTilt = math.sin(_time * 1.8) * 0.035;
    double jitterX = 0;

    switch (_mood) {
      case ProfessorAnimation.greeting:
        bounceY = -math.sin(_time * 6.0).abs() * 11;
        headTilt = math.sin(_time * 4.0) * 0.08;
        break;
      case ProfessorAnimation.explaining:
      case ProfessorAnimation.magic:
        bounceY = math.sin(_time * 4.0) * 3.0;
        headTilt = 0.05 + math.sin(_time * 2.5) * 0.04;
        break;
      case ProfessorAnimation.eureka:
        bounceY =
            -math.sin(_moodTime * 6.5).abs() * 14 * math.exp(-_moodTime * 0.35) +
                math.sin(_time * 4.0) * 3;
        headTilt = -0.05;
        break;
      case ProfessorAnimation.thinking:
      case ProfessorAnimation.detective:
        bounceY = math.sin(_time * 2.0) * 2.0;
        headTilt = -0.14 + math.sin(_time * 1.6) * 0.05;
        break;
      case ProfessorAnimation.warning:
      case ProfessorAnimation.mindBlown:
      case ProfessorAnimation.stopwatch:
        jitterX = math.sin(_time * 34) * 2.5;
        bounceY = -math.sin(_time * 8.0).abs() * 5;
        headTilt = math.sin(_time * 12) * 0.07;
        break;
      case ProfessorAnimation.coffee:
      case ProfessorAnimation.reading:
        bounceY = math.sin(_time * 1.8) * 2.5;
        headTilt = math.sin(_time * 1.2) * 0.04;
        break;
      case ProfessorAnimation.celebrating:
      case ProfessorAnimation.trophy:
      case ProfessorAnimation.rocket:
        bounceY = -math.sin(_time * 7.2).abs() * 16;
        headTilt = math.sin(_time * 5.0) * 0.1;
        break;
      case ProfessorAnimation.coding:
        bounceY = math.sin(_time * 14) * 1.8;
        headTilt = 0.08;
        break;
      case ProfessorAnimation.laughing:
        bounceY = -math.sin(_time * 12).abs() * 8;
        headTilt = -0.1 + math.sin(_time * 10) * 0.09;
        break;
      case ProfessorAnimation.sleepy:
        bounceY = math.sin(_time * 1.2) * 3;
        headTilt = 0.16 + math.sin(_time * 1.2) * 0.08;
        break;
      case ProfessorAnimation.superhero:
        bounceY = -12 + math.sin(_time * 3.5) * 6; // Flotación heroica.
        headTilt = -0.04;
        break;
      case ProfessorAnimation.scientist:
        bounceY = math.sin(_time * 3.6) * 3;
        headTilt = 0.06;
        break;
      case ProfessorAnimation.music:
      case ProfessorAnimation.dj:
        bounceY = -math.sin(_time * 7.5).abs() * 6;
        headTilt = math.sin(_time * 7.5) * 0.14; // Cabeceo rítmico.
        break;
      case ProfessorAnimation.surfing:
        bounceY = -8 + math.sin(_time * 5.2) * 8;
        headTilt = math.cos(_time * 5.2) * 0.12;
        break;
      case ProfessorAnimation.withMemiWave:
      case ProfessorAnimation.withMemiCelebrate:
      case ProfessorAnimation.graduation:
        bounceY = -math.sin(_time * 6.8).abs() * 12;
        headTilt = math.sin(_time * 4.5) * 0.08;
        break;
      case ProfessorAnimation.withMemiAlert:
        jitterX = math.sin(_time * 28) * 2.2;
        bounceY = -math.sin(_time * 7.0).abs() * 5;
        headTilt = math.sin(_time * 10) * 0.06;
        break;
      case ProfessorAnimation.withMemiExplain:
      case ProfessorAnimation.withMemiMagic:
      case ProfessorAnimation.archery:
      case ProfessorAnimation.hourglass:
        bounceY = math.sin(_time * 3.5) * 4;
        headTilt = 0.04 + math.sin(_time * 2.4) * 0.05;
        break;
      case ProfessorAnimation.astronaut:
      case ProfessorAnimation.meditating:
        bounceY = -14 + math.sin(_time * 2.1) * 8; // Gravedad cero / levitación zen.
        headTilt = math.sin(_time * 1.4) * 0.06;
        break;
      case ProfessorAnimation.chef:
      case ProfessorAnimation.juggling:
      case ProfessorAnimation.exercising:
        bounceY = -math.sin(_time * 8.5).abs() * 9;
        headTilt = math.sin(_time * 4.2) * 0.08;
        break;
      case ProfessorAnimation.ninja:
      case ProfessorAnimation.bugHunter:
        jitterX = math.sin(_time * 14) * 5;
        bounceY = -math.sin(_time * 9).abs() * 8;
        headTilt = 0.09;
        break;
      case ProfessorAnimation.robot:
        bounceY = (math.sin(_time * 6) > 0) ? -4.0 : 0.0; // Movimiento mecánico discreto.
        headTilt = (math.sin(_time * 3) > 0) ? 0.06 : -0.06;
        break;
      case ProfessorAnimation.telescope:
      case ProfessorAnimation.botanist:
      case ProfessorAnimation.watering:
      case ProfessorAnimation.tasting:
      case ProfessorAnimation.painting:
      case ProfessorAnimation.fireworks:
      case ProfessorAnimation.pirate:
      case ProfessorAnimation.king:
      case ProfessorAnimation.wizard:
      case ProfessorAnimation.photograph:
      case ProfessorAnimation.megaphone:
      case ProfessorAnimation.compass:
        bounceY = math.sin(_time * 3.8) * 4.5;
        headTilt = math.sin(_time * 2.2) * 0.06;
        break;
    }

    final tapLift = math.sin(_tapBounce * math.pi) * 16;

    canvas.save();
    canvas.translate(baseX + jitterX, deskY + bounceY - tapLift);
    canvas.scale(scale, scale);

    // Sombra proyectada sobre el escritorio.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, -bounceY + tapLift + 4),
        width: 112,
        height: 14,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.32),
    );

    // Capa ondeante detrás del torso en modo Superhéroe.
    if (_mood == ProfessorAnimation.superhero) {
      final capeWave = math.sin(_time * 9) * 12;
      final cape = Path()
        ..moveTo(-26, -70)
        ..quadraticBezierTo(-74, -44 + capeWave, -86, 4 + capeWave * 0.6)
        ..lineTo(-24, 0)
        ..close();
      canvas.drawPath(cape, Paint()..color = const Color(0xFFE11D48));
    }

    // Torso (cárdigan índigo moderno + camisa blanca + pajarita coral).
    final bodyPath = RRect.fromRectAndCorners(
      const Rect.fromLTRB(-44, -76, 44, 6),
      topLeft: const Radius.circular(34),
      topRight: const Radius.circular(34),
      bottomLeft: const Radius.circular(8),
      bottomRight: const Radius.circular(8),
    );
    canvas.drawRRect(
      bodyPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _mood == ProfessorAnimation.scientist
              ? const [Color(0xFFF8FAFC), Color(0xFFCBD5E1)] // Bata de laboratorio.
              : const [Color(0xFF4F46E5), Color(0xFF312E81)],
        ).createShader(bodyPath.outerRect),
    );

    // Cuello de camisa blanca.
    final collar = Path()
      ..moveTo(-16, -74)
      ..lineTo(0, -40)
      ..lineTo(16, -74)
      ..close();
    canvas.drawPath(collar, Paint()..color = const Color(0xFFF8FAFC));

    // Pajarita coral característica del Profesor Memo.
    final bowtiePaint = Paint()..color = const Color(0xFFF43F5E);
    final leftBow = Path()
      ..moveTo(0, -60)
      ..lineTo(-14, -67)
      ..lineTo(-14, -53)
      ..close();
    final rightBow = Path()
      ..moveTo(0, -60)
      ..lineTo(14, -67)
      ..lineTo(14, -53)
      ..close();
    canvas.drawPath(leftBow, bowtiePaint);
    canvas.drawPath(rightBow, bowtiePaint);
    canvas.drawCircle(
      const Offset(0, -60),
      4,
      Paint()..color = const Color(0xFFFB7185),
    );

    // Insignia de bolsillo.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(16, -44, 18, 12),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF818CF8).withValues(alpha: 0.55),
    );

    // Brazos y accesorios específicos de cada animación.
    _drawArmsAndProps(canvas);

    // Cuello.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-11, -86, 22, 18),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFF3C6A5),
    );

    // Grupo de la cabeza (gira con headTilt).
    canvas.save();
    canvas.translate(0, -118);
    canvas.rotate(headTilt);
    _drawHead(canvas);
    canvas.restore();

    canvas.restore();
  }

  /// Dibuja ambos brazos y los objetos/accesorios de las 20 animaciones.
  void _drawArmsAndProps(Canvas canvas) {
    final sleeveColor = _mood == ProfessorAnimation.scientist
        ? const Color(0xFFE2E8F0)
        : const Color(0xFF4338CA);
    final sleevePaint = Paint()
      ..color = sleeveColor
      ..strokeWidth = 17
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final handPaint = Paint()..color = const Color(0xFFFBD3B6);

    switch (_mood) {
      case ProfessorAnimation.greeting:
        canvas.drawLine(const Offset(-38, -56), const Offset(-52, -24), sleevePaint);
        canvas.drawCircle(const Offset(-52, -22), 9, handPaint);

        final wave = math.sin(_time * 11) * 16;
        final handPos = Offset(58 + wave * 0.6, -104 + wave.abs() * 0.2);
        canvas.drawLine(const Offset(36, -56), handPos, sleevePaint);
        canvas.drawCircle(handPos, 9.5, handPaint);
        break;

      case ProfessorAnimation.explaining:
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -24), sleevePaint);
        canvas.drawCircle(const Offset(-48, -22), 9, handPaint);

        final pointY = -72 + math.sin(_time * 4.5) * 8;
        final handPos = Offset(62, pointY);
        canvas.drawLine(const Offset(36, -56), handPos, sleevePaint);
        canvas.drawLine(
          handPos,
          Offset(102, pointY - 22),
          Paint()
            ..color = const Color(0xFF38BDF8)
            ..strokeWidth = 3.5
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(handPos, 9, handPaint);
        break;

      case ProfessorAnimation.thinking:
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);

        final chinPos = Offset(14, -84 + math.sin(_time * 3) * 2);
        canvas.drawLine(const Offset(36, -56), const Offset(48, -42), sleevePaint);
        canvas.drawLine(const Offset(48, -42), chinPos, sleevePaint);
        canvas.drawCircle(chinPos, 9, handPaint);
        break;

      case ProfessorAnimation.celebrating:
      case ProfessorAnimation.eureka:
        final lift = math.sin(_time * 9) * 8;
        final lHand = Offset(-56, -104 + lift);
        final rHand = Offset(56, -104 - lift);
        canvas.drawLine(const Offset(-36, -56), lHand, sleevePaint);
        canvas.drawLine(const Offset(36, -56), rHand, sleevePaint);
        canvas.drawCircle(lHand, 9.5, handPaint);
        canvas.drawCircle(rHand, 9.5, handPaint);
        break;

      case ProfessorAnimation.warning:
      case ProfessorAnimation.mindBlown:
        final shake = math.sin(_time * 26) * 3;
        final yTarget = _mood == ProfessorAnimation.mindBlown ? -112.0 : -78.0;
        final lHand = Offset(-46 + shake, yTarget);
        final rHand = Offset(46 - shake, yTarget);
        canvas.drawLine(const Offset(-36, -56), lHand, sleevePaint);
        canvas.drawLine(const Offset(36, -56), rHand, sleevePaint);
        canvas.drawCircle(lHand, 9, handPaint);
        canvas.drawCircle(rHand, 9, handPaint);
        break;

      case ProfessorAnimation.coffee:
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);

        final mugY = -48 + math.sin(_time * 2.2) * 3;
        final handPos = Offset(48, mugY);
        canvas.drawLine(const Offset(36, -56), handPos, sleevePaint);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(44, mugY - 14, 24, 24),
            const Radius.circular(6),
          ),
          Paint()..color = const Color(0xFF10B981),
        );
        canvas.drawArc(
          Rect.fromLTWH(64, mugY - 9, 10, 14),
          -math.pi / 2,
          math.pi,
          false,
          Paint()
            ..color = const Color(0xFF10B981)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
        // Vapor ascendente animado.
        for (var i = 0; i < 2; i++) {
          final steamPhase = (_time * 1.8 + i * 0.9) % 1.0;
          final sx = 52.0 + i * 8 + math.sin(_time * 5 + i) * 3;
          final sy = mugY - 18 - steamPhase * 22;
          canvas.drawCircle(
            Offset(sx, sy),
            3.5 * (1 - steamPhase * 0.4),
            Paint()..color = Colors.white.withValues(alpha: (1 - steamPhase) * 0.65),
          );
        }
        canvas.drawCircle(handPos, 8.5, handPaint);
        break;

      case ProfessorAnimation.coding:
        // Portátil holográfico + manos tecleando rápido.
        final lType = math.sin(_time * 22) * 4;
        final rType = math.cos(_time * 22) * 4;
        canvas.drawLine(const Offset(-36, -56), Offset(-24, -18 + lType), sleevePaint);
        canvas.drawLine(const Offset(36, -56), Offset(24, -18 + rType), sleevePaint);
        canvas.drawCircle(Offset(-24, -18 + lType), 8, handPaint);
        canvas.drawCircle(Offset(24, -18 + rType), 8, handPaint);
        // Pantalla del portátil.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-34, -36, 68, 36),
            const Radius.circular(8),
          ),
          Paint()..color = const Color(0xFF0F172A),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-34, -36, 68, 36),
            const Radius.circular(8),
          ),
          Paint()
            ..color = const Color(0xFF06B6D4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
        canvas.drawCircle(
          const Offset(0, -18),
          6,
          Paint()..color = const Color(0xFF22D3EE).withValues(alpha: 0.75),
        );
        break;

      case ProfessorAnimation.detective:
        // Lupa gigante inspeccionando al frente.
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);

        final glassOffset = Offset(34 + math.sin(_time * 2.5) * 6, -96);
        canvas.drawLine(const Offset(36, -56), glassOffset + const Offset(10, 24), sleevePaint);
        // Mango de la lupa.
        canvas.drawLine(
          glassOffset + const Offset(10, 14),
          glassOffset + const Offset(20, 34),
          Paint()
            ..color = const Color(0xFF92400E)
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round,
        );
        // Lente brillante.
        canvas.drawCircle(
          glassOffset,
          18,
          Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.25),
        );
        canvas.drawCircle(
          glassOffset,
          18,
          Paint()
            ..color = const Color(0xFFF59E0B)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4,
        );
        canvas.drawCircle(glassOffset + const Offset(14, 24), 8.5, handPaint);
        break;

      case ProfessorAnimation.laughing:
        // Brazos sujetándose la barriga riendo.
        final laughBounce = math.sin(_time * 16) * 3;
        canvas.drawLine(const Offset(-36, -56), Offset(-18, -26 + laughBounce), sleevePaint);
        canvas.drawLine(const Offset(36, -56), Offset(18, -26 - laughBounce), sleevePaint);
        canvas.drawCircle(Offset(-18, -26 + laughBounce), 9, handPaint);
        canvas.drawCircle(Offset(18, -26 - laughBounce), 9, handPaint);
        break;

      case ProfessorAnimation.sleepy:
        // Brazos caídos descansando.
        canvas.drawLine(const Offset(-38, -56), const Offset(-46, -14), sleevePaint);
        canvas.drawLine(const Offset(38, -56), const Offset(46, -14), sleevePaint);
        canvas.drawCircle(const Offset(-46, -12), 9, handPaint);
        canvas.drawCircle(const Offset(46, -12), 9, handPaint);
        break;

      case ProfessorAnimation.superhero:
        // Manos en la cintura en pose heroica.
        canvas.drawLine(const Offset(-36, -56), const Offset(-56, -34), sleevePaint);
        canvas.drawLine(const Offset(-56, -34), const Offset(-38, -18), sleevePaint);
        canvas.drawLine(const Offset(36, -56), const Offset(56, -34), sleevePaint);
        canvas.drawLine(const Offset(56, -34), const Offset(38, -18), sleevePaint);
        canvas.drawCircle(const Offset(-38, -18), 8.5, handPaint);
        canvas.drawCircle(const Offset(38, -18), 8.5, handPaint);
        break;

      case ProfessorAnimation.magic:
        // Varita mágica brillante apuntando a la derecha.
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);

        final wandY = -78 + math.sin(_time * 8) * 10;
        final handPos = Offset(56, wandY);
        canvas.drawLine(const Offset(36, -56), handPos, sleevePaint);
        final tip = Offset(94, wandY - 26);
        canvas.drawLine(
          handPos,
          tip,
          Paint()
            ..color = const Color(0xFF7C3AED)
            ..strokeWidth = 4.5
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(
          tip,
          7,
          Paint()
            ..color = const Color(0xFFFDE047)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
        canvas.drawCircle(tip, 4, Paint()..color = Colors.white);
        canvas.drawCircle(handPos, 8.5, handPaint);
        break;

      case ProfessorAnimation.scientist:
        // Sostiene matraz Erlenmeyer con líquido verde neón burbujeando.
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);

        final flaskCenter = Offset(58, -52 + math.sin(_time * 4) * 4);
        canvas.drawLine(const Offset(36, -56), flaskCenter + const Offset(-8, 4), sleevePaint);
        final flask = Path()
          ..moveTo(flaskCenter.dx - 5, flaskCenter.dy - 18)
          ..lineTo(flaskCenter.dx + 5, flaskCenter.dy - 18)
          ..lineTo(flaskCenter.dx + 16, flaskCenter.dy + 12)
          ..lineTo(flaskCenter.dx - 16, flaskCenter.dy + 12)
          ..close();
        canvas.drawPath(flask, Paint()..color = const Color(0xFF22C55E).withValues(alpha: 0.85));
        canvas.drawPath(
          flask,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
        // Burbujas químicas subiendo.
        for (var i = 0; i < 3; i++) {
          final bp = (_time * 1.6 + i * 0.35) % 1.0;
          canvas.drawCircle(
            Offset(flaskCenter.dx + (i - 1) * 5, flaskCenter.dy - 20 - bp * 26),
            3.2 * (1 - bp * 0.3),
            Paint()..color = const Color(0xFF86EFAC).withValues(alpha: 1 - bp),
          );
        }
        canvas.drawCircle(flaskCenter + const Offset(-8, 4), 8.5, handPaint);
        break;

      case ProfessorAnimation.music:
        // Brazos siguiendo el ritmo musical.
        final beat = math.sin(_time * 7.5) * 10;
        canvas.drawLine(const Offset(-36, -56), Offset(-54, -46 + beat), sleevePaint);
        canvas.drawLine(const Offset(36, -56), Offset(54, -46 - beat), sleevePaint);
        canvas.drawCircle(Offset(-54, -46 + beat), 9, handPaint);
        canvas.drawCircle(Offset(54, -46 - beat), 9, handPaint);
        break;

      case ProfessorAnimation.stopwatch:
        // Sostiene cronómetro vibrante.
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);

        final watchCenter = Offset(58 + math.sin(_time * 40) * 2, -62);
        canvas.drawLine(const Offset(36, -56), watchCenter + const Offset(-10, 12), sleevePaint);
        canvas.drawCircle(watchCenter, 16, Paint()..color = const Color(0xFFF8FAFC));
        canvas.drawCircle(
          watchCenter,
          16,
          Paint()
            ..color = const Color(0xFFF43F5E)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5,
        );
        // Manecilla girando rápido.
        final handAngle = _time * 12;
        canvas.drawLine(
          watchCenter,
          watchCenter + Offset(math.cos(handAngle) * 11, math.sin(handAngle) * 11),
          Paint()
            ..color = const Color(0xFF0F172A)
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(watchCenter + const Offset(-10, 12), 8.5, handPaint);
        break;

      case ProfessorAnimation.trophy:
        // Levanta trofeo dorado brillante.
        canvas.drawLine(const Offset(-38, -56), const Offset(-52, -88), sleevePaint);
        canvas.drawCircle(const Offset(-52, -88), 9, handPaint);

        final cupY = -98 + math.sin(_time * 6) * 5;
        final handPos = Offset(52, cupY + 12);
        canvas.drawLine(const Offset(36, -56), handPos, sleevePaint);
        final gold = Paint()..color = const Color(0xFFFACC15);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromCenter(center: Offset(52, cupY - 8), width: 26, height: 22),
            bottomLeft: const Radius.circular(12),
            bottomRight: const Radius.circular(12),
          ),
          gold,
        );
        canvas.drawRect(Rect.fromLTWH(49, cupY + 3, 6, 9), gold);
        canvas.drawRect(Rect.fromLTWH(42, cupY + 11, 20, 5), gold);
        canvas.drawCircle(handPos, 8.5, handPaint);
        break;

      case ProfessorAnimation.reading:
        // Sostiene libro abierto frente al pecho.
        canvas.drawLine(const Offset(-36, -56), const Offset(-26, -26), sleevePaint);
        canvas.drawLine(const Offset(36, -56), const Offset(26, -26), sleevePaint);
        // Páginas izquierda y derecha.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-32, -46, 31, 34),
            const Radius.circular(4),
          ),
          Paint()..color = const Color(0xFFF8FAFC),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(1, -46, 31, 34),
            const Radius.circular(4),
          ),
          Paint()..color = const Color(0xFFE2E8F0),
        );
        // Lomo verde azulado.
        canvas.drawRect(
          const Rect.fromLTWH(-2, -46, 4, 34),
          Paint()..color = const Color(0xFF14B8A6),
        );
        canvas.drawCircle(const Offset(-28, -24), 8, handPaint);
        canvas.drawCircle(const Offset(28, -24), 8, handPaint);
        break;

      case ProfessorAnimation.rocket:
        // Señala hacia el cielo mientras despega el cohete.
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);
        canvas.drawLine(const Offset(36, -56), const Offset(62, -102), sleevePaint);
        canvas.drawCircle(const Offset(62, -102), 9, handPaint);
        break;

      case ProfessorAnimation.telescope:
        // Telescopio dorado apuntando hacia las estrellas.
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);
        canvas.drawLine(const Offset(36, -56), const Offset(54, -76), sleevePaint);
        canvas.drawLine(
          const Offset(42, -74),
          const Offset(96, -108),
          Paint()
            ..color = const Color(0xFFF59E0B)
            ..strokeWidth = 10
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(const Offset(96, -108), 7, Paint()..color = const Color(0xFF38BDF8));
        canvas.drawCircle(const Offset(54, -76), 8.5, handPaint);
        break;

      case ProfessorAnimation.astronaut:
        // Brazos flotando suavemente en gravedad cero.
        final drift = math.sin(_time * 2.4) * 10;
        canvas.drawLine(const Offset(-36, -56), Offset(-58, -68 + drift), sleevePaint);
        canvas.drawLine(const Offset(36, -56), Offset(58, -68 - drift), sleevePaint);
        canvas.drawCircle(Offset(-58, -68 + drift), 9, Paint()..color = Colors.white);
        canvas.drawCircle(Offset(58, -68 - drift), 9, Paint()..color = Colors.white);
        break;

      case ProfessorAnimation.botanist:
        // Maceta con brote verde creciendo dinámicamente.
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);
        canvas.drawLine(const Offset(36, -56), const Offset(52, -46), sleevePaint);
        // Maceta terracota.
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(46, -46, 26, 20), const Radius.circular(4)),
          Paint()..color = const Color(0xFFC2410C),
        );
        // Tallo y hojas verdes oscilando.
        final leafSway = math.sin(_time * 4) * 4;
        canvas.drawLine(
          const Offset(59, -46),
          Offset(59 + leafSway, -72),
          Paint()
            ..color = const Color(0xFF16A34A)
            ..strokeWidth = 3.5,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(51 + leafSway, -66), width: 14, height: 8),
          Paint()..color = const Color(0xFF22C55E),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(67 + leafSway, -68), width: 14, height: 8),
          Paint()..color = const Color(0xFF4ADE80),
        );
        canvas.drawCircle(const Offset(48, -44), 8.5, handPaint);
        break;

      case ProfessorAnimation.watering:
        // Regadera azul vertiendo gotas animadas.
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);
        canvas.drawLine(const Offset(36, -56), const Offset(54, -64), sleevePaint);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(48, -74, 24, 18), const Radius.circular(5)),
          Paint()..color = const Color(0xFF06B6D4),
        );
        canvas.drawLine(
          const Offset(72, -66),
          const Offset(88, -74),
          Paint()
            ..color = const Color(0xFF06B6D4)
            ..strokeWidth = 4.5,
        );
        for (var i = 0; i < 3; i++) {
          final dp = (_time * 2.4 + i * 0.33) % 1.0;
          canvas.drawCircle(
            Offset(88 + i * 4, -70 + dp * 38),
            2.8,
            Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 1 - dp),
          );
        }
        canvas.drawCircle(const Offset(52, -62), 8.5, handPaint);
        break;

      case ProfessorAnimation.chef:
        // Sartén lanzando ingredientes dorados al aire.
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);
        final toss = math.sin(_time * 8) * 6;
        canvas.drawLine(const Offset(36, -56), Offset(52, -46 + toss), sleevePaint);
        canvas.drawLine(
          Offset(52, -46 + toss),
          Offset(84, -46 + toss),
          Paint()
            ..color = const Color(0xFF334155)
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round,
        );
        final foodArc = -math.sin(_time * 8).abs() * 26;
        canvas.drawCircle(Offset(76, -54 + foodArc), 5, Paint()..color = const Color(0xFFF59E0B));
        canvas.drawCircle(Offset(84, -52 + foodArc * 0.8), 4.5, Paint()..color = const Color(0xFF22C55E));
        canvas.drawCircle(Offset(52, -46 + toss), 8.5, handPaint);
        break;

      case ProfessorAnimation.tasting:
        // Cuchara de degustación acercándose felizmente.
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);
        final spoonY = -68 + math.sin(_time * 4) * 5;
        canvas.drawLine(const Offset(36, -56), Offset(44, spoonY), sleevePaint);
        canvas.drawLine(
          Offset(44, spoonY),
          Offset(26, spoonY - 12),
          Paint()
            ..color = const Color(0xFFCBD5E1)
            ..strokeWidth = 3.5,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(22, spoonY - 14), width: 12, height: 7),
          Paint()..color = const Color(0xFFF59E0B),
        );
        canvas.drawCircle(Offset(44, spoonY), 8.5, handPaint);
        break;

      case ProfessorAnimation.robot:
        // Brazos en ángulo recto de 90 grados estilo robot.
        final armLift = (math.sin(_time * 6) > 0) ? -8.0 : 4.0;
        canvas.drawLine(const Offset(-36, -56), const Offset(-56, -56), sleevePaint);
        canvas.drawLine(const Offset(-56, -56), Offset(-56, -34 + armLift), sleevePaint);
        canvas.drawLine(const Offset(36, -56), const Offset(56, -56), sleevePaint);
        canvas.drawLine(const Offset(56, -56), Offset(56, -34 - armLift), sleevePaint);
        canvas.drawRect(Rect.fromCenter(center: Offset(-56, -30 + armLift), width: 14, height: 10), Paint()..color = const Color(0xFF06B6D4));
        canvas.drawRect(Rect.fromCenter(center: Offset(56, -30 - armLift), width: 14, height: 10), Paint()..color = const Color(0xFF06B6D4));
        break;

      case ProfessorAnimation.bugHunter:
        // Red cazamariposas buscando un bug rojo pixelado.
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);
        final swing = math.sin(_time * 7) * 14;
        canvas.drawLine(const Offset(36, -56), Offset(56, -72 + swing * 0.4), sleevePaint);
        canvas.drawLine(
          Offset(56, -72 + swing * 0.4),
          Offset(88, -102 + swing),
          Paint()
            ..color = const Color(0xFF94A3B8)
            ..strokeWidth = 3.5,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(94, -106 + swing), width: 22, height: 16),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
        // Bug inquieto revoloteando.
        canvas.drawCircle(
          Offset(86 + math.cos(_time * 11) * 12, -118 + math.sin(_time * 13) * 8),
          5,
          Paint()..color = const Color(0xFFEF4444),
        );
        canvas.drawCircle(Offset(56, -72 + swing * 0.4), 8.5, handPaint);
        break;

      case ProfessorAnimation.painting:
        // Paleta de pintor + pincel colorido.
        canvas.drawLine(const Offset(-36, -56), const Offset(-50, -40), sleevePaint);
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(-54, -40), width: 28, height: 20),
          Paint()..color = const Color(0xFFD97706),
        );
        canvas.drawCircle(const Offset(-60, -43), 3, Paint()..color = const Color(0xFFEF4444));
        canvas.drawCircle(const Offset(-52, -45), 3, Paint()..color = const Color(0xFF38BDF8));
        canvas.drawCircle(const Offset(-48, -37), 3, Paint()..color = const Color(0xFF22C55E));
        final brushY = -66 + math.sin(_time * 6) * 10;
        canvas.drawLine(const Offset(36, -56), Offset(56, brushY), sleevePaint);
        canvas.drawLine(
          Offset(56, brushY),
          Offset(78, brushY - 14),
          Paint()
            ..color = const Color(0xFFDB2777)
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(Offset(56, brushY), 8.5, handPaint);
        break;

      case ProfessorAnimation.meditating:
        // Postura zen con manos abiertas a los costados.
        canvas.drawLine(const Offset(-36, -56), const Offset(-54, -26), sleevePaint);
        canvas.drawLine(const Offset(36, -56), const Offset(54, -26), sleevePaint);
        canvas.drawCircle(const Offset(-54, -26), 9, handPaint);
        canvas.drawCircle(const Offset(54, -26), 9, handPaint);
        break;

      case ProfessorAnimation.exercising:
        // Levantando una mancuerna animada con ambos brazos.
        final lift = -math.sin(_time * 7).abs() * 18;
        final barY = -92 + lift;
        canvas.drawLine(const Offset(-36, -56), Offset(-48, barY), sleevePaint);
        canvas.drawLine(const Offset(36, -56), Offset(48, barY), sleevePaint);
        canvas.drawLine(
          Offset(-64, barY),
          Offset(64, barY),
          Paint()
            ..color = const Color(0xFF94A3B8)
            ..strokeWidth = 5,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-62, barY), width: 12, height: 24), const Radius.circular(4)),
          Paint()..color = const Color(0xFF10B981),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(62, barY), width: 12, height: 24), const Radius.circular(4)),
          Paint()..color = const Color(0xFF10B981),
        );
        canvas.drawCircle(Offset(-48, barY), 8.5, handPaint);
        canvas.drawCircle(Offset(48, barY), 8.5, handPaint);
        break;

      case ProfessorAnimation.fireworks:
      case ProfessorAnimation.king:
      case ProfessorAnimation.pirate:
      case ProfessorAnimation.ninja:
      case ProfessorAnimation.wizard:
        // Pose dinámica levantando el brazo derecho con entusiasmo.
        final lift = math.sin(_time * 6) * 8;
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);
        canvas.drawLine(const Offset(36, -56), Offset(56, -92 + lift), sleevePaint);
        canvas.drawCircle(Offset(56, -92 + lift), 9, handPaint);
        break;

      case ProfessorAnimation.photograph:
        // Cámara moderna con destello flash intermitente.
        canvas.drawLine(const Offset(-36, -56), const Offset(-20, -40), sleevePaint);
        canvas.drawLine(const Offset(36, -56), const Offset(20, -40), sleevePaint);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-22, -52, 44, 28), const Radius.circular(7)),
          Paint()..color = const Color(0xFF1E293B),
        );
        canvas.drawCircle(const Offset(0, -38), 9, Paint()..color = const Color(0xFF38BDF8));
        if (math.sin(_time * 5) > 0.85) {
          canvas.drawCircle(
            const Offset(14, -50),
            20,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.7)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
          );
        }
        canvas.drawCircle(const Offset(-22, -38), 8, handPaint);
        canvas.drawCircle(const Offset(22, -38), 8, handPaint);
        break;

      case ProfessorAnimation.megaphone:
        // Megáfono proyectando ondas de sonido hacia la derecha.
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);
        canvas.drawLine(const Offset(36, -56), const Offset(52, -74), sleevePaint);
        final cone = Path()
          ..moveTo(46, -78)
          ..lineTo(86, -94)
          ..lineTo(86, -62)
          ..close();
        canvas.drawPath(cone, Paint()..color = const Color(0xFFEF4444));
        for (var i = 0; i < 3; i++) {
          final wave = (_time * 2.2 + i * 0.33) % 1.0;
          canvas.drawArc(
            Rect.fromCenter(center: const Offset(86, -78), width: 16 + wave * 34, height: 22 + wave * 36),
            -0.8,
            1.6,
            false,
            Paint()
              ..color = const Color(0xFFFCA5A5).withValues(alpha: 1 - wave)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5,
          );
        }
        canvas.drawCircle(const Offset(52, -74), 8.5, handPaint);
        break;

      case ProfessorAnimation.compass:
        // Brújula brillante girando su aguja.
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);
        final cc = const Offset(58, -58);
        canvas.drawLine(const Offset(36, -56), cc + const Offset(-8, 8), sleevePaint);
        canvas.drawCircle(cc, 16, Paint()..color = const Color(0xFFF8FAFC));
        canvas.drawCircle(
          cc,
          16,
          Paint()
            ..color = const Color(0xFF0D9488)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5,
        );
        final a = math.sin(_time * 3) * 1.4;
        canvas.drawLine(
          cc,
          cc + Offset(math.cos(a) * 11, math.sin(a) * 11),
          Paint()
            ..color = const Color(0xFFEF4444)
            ..strokeWidth = 3,
        );
        canvas.drawCircle(cc + const Offset(-8, 8), 8.5, handPaint);
        break;

      case ProfessorAnimation.juggling:
        // Brazos y 3 bolas luminosas haciendo malabares en arco.
        final j = math.sin(_time * 9) * 8;
        canvas.drawLine(const Offset(-36, -56), Offset(-52, -46 + j), sleevePaint);
        canvas.drawLine(const Offset(36, -56), Offset(52, -46 - j), sleevePaint);
        canvas.drawCircle(Offset(-52, -46 + j), 8.5, handPaint);
        canvas.drawCircle(Offset(52, -46 - j), 8.5, handPaint);
        const ballColors = [Color(0xFFEC4899), Color(0xFF38BDF8), Color(0xFFFACC15)];
        for (var i = 0; i < 3; i++) {
          final p = _time * 4.5 + i * (math.pi * 2 / 3);
          final bx = math.cos(p) * 52;
          final by = -86 - math.sin(p).abs() * 44;
          canvas.drawCircle(Offset(bx, by), 7, Paint()..color = ballColors[i]);
        }
        break;

      case ProfessorAnimation.withMemiWave:
      case ProfessorAnimation.withMemiCelebrate:
      case ProfessorAnimation.withMemiExplain:
      case ProfessorAnimation.withMemiAlert:
      case ProfessorAnimation.withMemiMagic:
        // El profesor interactúa con la mascota Memi dibujada a su lado derecho.
        final wave = math.sin(_time * 8) * 10;
        canvas.drawLine(const Offset(-36, -56), Offset(-54, -92 + wave), sleevePaint);
        canvas.drawCircle(Offset(-54, -92 + wave), 9, handPaint);
        canvas.drawLine(const Offset(36, -56), const Offset(56, -72), sleevePaint);
        canvas.drawCircle(const Offset(56, -72), 9, handPaint);
        break;

      case ProfessorAnimation.surfing:
        // Brazos equilibrándose sobre la tabla de surf luminosa.
        final bal = math.sin(_time * 5.2) * 12;
        canvas.drawLine(const Offset(-36, -56), Offset(-66, -62 + bal), sleevePaint);
        canvas.drawLine(const Offset(36, -56), Offset(66, -62 - bal), sleevePaint);
        canvas.drawCircle(Offset(-66, -62 + bal), 8.5, handPaint);
        canvas.drawCircle(Offset(66, -62 - bal), 8.5, handPaint);
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, 6), width: 120, height: 18),
          Paint()..color = const Color(0xFF06B6D4),
        );
        break;

      case ProfessorAnimation.dj:
        // Mesa de DJ con dos vinilos giratorios.
        final beat = math.sin(_time * 12) * 4;
        canvas.drawLine(const Offset(-36, -56), Offset(-26, -20 + beat), sleevePaint);
        canvas.drawLine(const Offset(36, -56), Offset(26, -20 - beat), sleevePaint);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-46, -24, 92, 24), const Radius.circular(6)),
          Paint()..color = const Color(0xFF1E293B),
        );
        canvas.drawCircle(const Offset(-24, -12), 9, Paint()..color = const Color(0xFFA855F7));
        canvas.drawCircle(const Offset(24, -12), 9, Paint()..color = const Color(0xFF38BDF8));
        canvas.drawCircle(Offset(-26, -20 + beat), 7.5, handPaint);
        canvas.drawCircle(Offset(26, -20 - beat), 7.5, handPaint);
        break;

      case ProfessorAnimation.archery:
        // Diana circular a la derecha con flecha clavada vibrando.
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);
        canvas.drawLine(const Offset(36, -56), const Offset(54, -68), sleevePaint);
        const target = Offset(86, -74);
        canvas.drawCircle(target, 18, Paint()..color = const Color(0xFFEF4444));
        canvas.drawCircle(target, 12, Paint()..color = Colors.white);
        canvas.drawCircle(target, 6, Paint()..color = const Color(0xFFEF4444));
        canvas.drawLine(
          const Offset(52, -74),
          target,
          Paint()
            ..color = const Color(0xFFFACC15)
            ..strokeWidth = 3.5,
        );
        canvas.drawCircle(const Offset(54, -68), 8.5, handPaint);
        break;

      case ProfessorAnimation.hourglass:
        // Reloj de arena brillante en la mano derecha.
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);
        final hc = Offset(58, -60 + math.sin(_time * 3) * 3);
        canvas.drawLine(const Offset(36, -56), hc + const Offset(-10, 6), sleevePaint);
        final topTri = Path()
          ..moveTo(hc.dx - 11, hc.dy - 14)
          ..lineTo(hc.dx + 11, hc.dy - 14)
          ..lineTo(hc.dx, hc.dy)
          ..close();
        final botTri = Path()
          ..moveTo(hc.dx - 11, hc.dy + 14)
          ..lineTo(hc.dx + 11, hc.dy + 14)
          ..lineTo(hc.dx, hc.dy)
          ..close();
        canvas.drawPath(topTri, Paint()..color = const Color(0xFFFDE047));
        canvas.drawPath(botTri, Paint()..color = const Color(0xFFF59E0B));
        canvas.drawCircle(hc + const Offset(-10, 6), 8.5, handPaint);
        break;

      case ProfessorAnimation.graduation:
        // Sostiene diploma enrollado con lazo rojo y celebra.
        canvas.drawLine(const Offset(-36, -56), const Offset(-54, -96), sleevePaint);
        canvas.drawCircle(const Offset(-54, -96), 9, handPaint);
        canvas.drawLine(const Offset(36, -56), const Offset(56, -78), sleevePaint);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(46, -86, 30, 12), const Radius.circular(6)),
          Paint()..color = Colors.white,
        );
        canvas.drawRect(const Rect.fromLTWH(59, -86, 4, 12), Paint()..color = const Color(0xFFEF4444));
        canvas.drawCircle(const Offset(56, -78), 8.5, handPaint);
        break;
    }
  }

  /// Dibuja la cabeza, cabello, auriculares (si aplica), ojos, gafas y boca.
  void _drawHead(Canvas canvas) {
    final skinPaint = Paint()..color = const Color(0xFFFBD3B6);
    canvas.drawCircle(const Offset(-36, 4), 9, skinPaint);
    canvas.drawCircle(const Offset(36, 4), 9, skinPaint);

    // Óvalo facial.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 72, height: 76),
        const Radius.circular(34),
      ),
      skinPaint,
    );

    // Mejillas sonrosadas.
    final cheekPaint =
        Paint()..color = const Color(0xFFF472B6).withValues(alpha: 0.25);
    canvas.drawOval(const Rect.fromLTWH(-28, 10, 13, 8), cheekPaint);
    canvas.drawOval(const Rect.fromLTWH(15, 10, 13, 8), cheekPaint);

    // Cabello moderno + mechón superior rebotón.
    final hairPaint = Paint()..color = const Color(0xFF1E293B);
    final hairPath = Path()
      ..moveTo(-36, -6)
      ..quadraticBezierTo(-38, -42, 0, -43)
      ..quadraticBezierTo(38, -42, 36, -6)
      ..quadraticBezierTo(20, -24, 0, -20)
      ..quadraticBezierTo(-20, -24, -36, -6)
      ..close();
    canvas.drawPath(hairPath, hairPaint);

    final tuftSway = math.sin(_time * 6) * 4;
    final tuft = Path()
      ..moveTo(-4, -40)
      ..quadraticBezierTo(4 + tuftSway, -58, 14 + tuftSway, -46)
      ..quadraticBezierTo(6, -42, 2, -38)
      ..close();
    canvas.drawPath(tuft, hairPaint);

    // Auriculares modernos en modo música.
    if (_mood == ProfessorAnimation.music) {
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(0, -2), width: 82, height: 84),
        math.pi,
        math.pi,
        false,
        Paint()
          ..color = const Color(0xFF3B82F6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-46, -10, 14, 28),
          const Radius.circular(7),
        ),
        Paint()..color = const Color(0xFF1D4ED8),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(32, -10, 14, 28),
          const Radius.circular(7),
        ),
        Paint()..color = const Color(0xFF1D4ED8),
      );
    }

    // Ojos expresivos.
    _drawEyes(canvas);

    // Gafas redondas modernas.
    canvas.save();
    if (_mood == ProfessorAnimation.warning ||
        _mood == ProfessorAnimation.mindBlown) {
      canvas.rotate(-0.08);
    }
    final glassFill =
        Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.14);
    final glassFrame = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    canvas.drawCircle(const Offset(-15, 0), 13, glassFill);
    canvas.drawCircle(const Offset(15, 0), 13, glassFill);
    canvas.drawCircle(const Offset(-15, 0), 13, glassFrame);
    canvas.drawCircle(const Offset(15, 0), 13, glassFrame);
    canvas.drawLine(const Offset(-2, 0), const Offset(2, 0), glassFrame);

    // Brillo anime en gafas para Eureka, Superhéroe y Coding.
    if (_mood == ProfessorAnimation.eureka ||
        _mood == ProfessorAnimation.superhero ||
        _mood == ProfessorAnimation.coding) {
      final shine = Paint()
        ..color = Colors.white.withValues(alpha: 0.78)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(-21, -5), const Offset(-11, 5), shine);
      canvas.drawLine(const Offset(9, -5), const Offset(19, 5), shine);
    }
    canvas.restore();

    // Cejas expresivas.
    final browPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    if (_mood == ProfessorAnimation.warning ||
        _mood == ProfessorAnimation.mindBlown) {
      canvas.drawLine(const Offset(-23, -16), const Offset(-9, -22), browPaint);
      canvas.drawLine(const Offset(9, -22), const Offset(23, -16), browPaint);
    } else if (_mood == ProfessorAnimation.thinking ||
        _mood == ProfessorAnimation.detective) {
      canvas.drawLine(const Offset(-23, -17), const Offset(-9, -17), browPaint);
      canvas.drawLine(const Offset(9, -21), const Offset(23, -18), browPaint);
    } else {
      canvas.drawLine(const Offset(-23, -17), const Offset(-9, -19), browPaint);
      canvas.drawLine(const Offset(9, -19), const Offset(23, -17), browPaint);
    }

    // Boca sincronizada con el texto.
    _drawMouth(canvas);

    // Sombreros, cascos y accesorios cefálicos según las 40 animaciones.
    _drawHeadgear(canvas);

    // Gota cómica de sudor en alerta o contrarreloj.
    if (_mood == ProfessorAnimation.warning ||
        _mood == ProfessorAnimation.stopwatch) {
      final dropY = -16 + ((_time * 24) % 24);
      final dropPath = Path()
        ..moveTo(29, dropY)
        ..quadraticBezierTo(34, dropY + 8, 29, dropY + 12)
        ..quadraticBezierTo(24, dropY + 8, 29, dropY)
        ..close();
      canvas.drawPath(dropPath, Paint()..color = const Color(0xFF38BDF8));
    }
  }

  /// Dibuja sombreros, coronas, cascos, cintas o parches sobre la cabeza del profesor.
  void _drawHeadgear(Canvas canvas) {
    switch (_mood) {
      case ProfessorAnimation.astronaut:
        // Casco burbuja transparente espacial.
        canvas.drawCircle(
          const Offset(0, -4),
          48,
          Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.16),
        );
        canvas.drawCircle(
          const Offset(0, -4),
          48,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
        break;
      case ProfessorAnimation.chef:
        // Gorro blanco alto de chef.
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-26, -56, 52, 20), const Radius.circular(6)),
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(const Offset(-14, -58), 14, Paint()..color = Colors.white);
        canvas.drawCircle(const Offset(0, -64), 16, Paint()..color = Colors.white);
        canvas.drawCircle(const Offset(14, -58), 14, Paint()..color = Colors.white);
        break;
      case ProfessorAnimation.king:
        // Corona dorada con gemas.
        final crown = Path()
          ..moveTo(-24, -36)
          ..lineTo(-28, -58)
          ..lineTo(-10, -46)
          ..lineTo(0, -64)
          ..lineTo(10, -46)
          ..lineTo(28, -58)
          ..lineTo(24, -36)
          ..close();
        canvas.drawPath(crown, Paint()..color = const Color(0xFFFACC15));
        canvas.drawCircle(const Offset(0, -45), 3.5, Paint()..color = const Color(0xFFEF4444));
        break;
      case ProfessorAnimation.wizard:
        // Sombrero puntiagudo estrellado de mago.
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -36), width: 78, height: 14),
          Paint()..color = const Color(0xFF5B21B6),
        );
        final cone = Path()
          ..moveTo(-24, -38)
          ..lineTo(4, -84)
          ..lineTo(24, -38)
          ..close();
        canvas.drawPath(cone, Paint()..color = const Color(0xFF6D28D9));
        canvas.drawCircle(const Offset(2, -56), 4, Paint()..color = const Color(0xFFFDE047));
        break;
      case ProfessorAnimation.ninja:
        // Cinta roja ninja en la frente con lazos ondeando.
        canvas.drawRect(
          const Rect.fromLTWH(-36, -26, 72, 10),
          Paint()..color = const Color(0xFFEF4444),
        );
        final tail = math.sin(_time * 10) * 6;
        canvas.drawLine(
          const Offset(36, -22),
          Offset(56, -26 + tail),
          Paint()
            ..color = const Color(0xFFEF4444)
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round,
        );
        break;
      case ProfessorAnimation.pirate:
        // Parche pirata sobre el ojo izquierdo.
        canvas.drawLine(
          const Offset(-34, -14),
          const Offset(34, 8),
          Paint()
            ..color = const Color(0xFF0F172A)
            ..strokeWidth = 2.5,
        );
        canvas.drawCircle(const Offset(-15, 0), 11, Paint()..color = const Color(0xFF0F172A));
        break;
      case ProfessorAnimation.robot:
        // Visor cibernético horizontal con láser rojo oscilante.
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-28, -8, 56, 16), const Radius.circular(6)),
          Paint()..color = const Color(0xFF0F172A),
        );
        final scanX = math.sin(_time * 6) * 18;
        canvas.drawCircle(Offset(scanX, 0), 5, Paint()..color = const Color(0xFFEF4444));
        break;
      case ProfessorAnimation.graduation:
        // Birrete académico clásico con borla dorada balanceándose.
        final cap = Path()
          ..moveTo(0, -68)
          ..lineTo(36, -52)
          ..lineTo(0, -36)
          ..lineTo(-36, -52)
          ..close();
        canvas.drawPath(cap, Paint()..color = const Color(0xFF0F172A));
        canvas.drawLine(
          const Offset(32, -52),
          Offset(34 + math.sin(_time * 6) * 4, -30),
          Paint()
            ..color = const Color(0xFFFACC15)
            ..strokeWidth = 3,
        );
        break;
      case ProfessorAnimation.surfing:
        // Gafas de sol oscuras estilosas.
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-28, -8, 24, 15), const Radius.circular(4)),
          Paint()..color = const Color(0xFF0F172A),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(4, -8, 24, 15), const Radius.circular(4)),
          Paint()..color = const Color(0xFF0F172A),
        );
        break;
      default:
        break;
    }
  }

  /// Dibuja los ojos con parpadeo, lectura horizontal o gestos cómicos.
  void _drawEyes(Canvas canvas) {
    final eyePaint = Paint()..color = const Color(0xFF0F172A);
    final arcPaint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    if (_mood == ProfessorAnimation.celebrating ||
        _mood == ProfessorAnimation.coffee ||
        _mood == ProfessorAnimation.laughing ||
        _mood == ProfessorAnimation.trophy) {
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(-15, 2), width: 12, height: 10),
        math.pi,
        math.pi,
        false,
        arcPaint,
      );
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(15, 2), width: 12, height: 10),
        math.pi,
        math.pi,
        false,
        arcPaint,
      );
      return;
    }

    if (_mood == ProfessorAnimation.sleepy) {
      // Ojos semicerrados hacia abajo.
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(-15, 0), width: 12, height: 8),
        0,
        math.pi,
        false,
        arcPaint,
      );
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(15, 0), width: 12, height: 8),
        0,
        math.pi,
        false,
        arcPaint,
      );
      return;
    }

    final winkLeft =
        _mood == ProfessorAnimation.greeting && math.sin(_time * 2.5) > 0.7;
    final readingShift = _mood == ProfessorAnimation.reading
        ? math.sin(_time * 3.5) * 3.0
        : 0.0;
    final pupilR = (_mood == ProfessorAnimation.warning ||
            _mood == ProfessorAnimation.mindBlown)
        ? 5.6
        : 4.2;

    if (_isBlinking || winkLeft) {
      canvas.drawLine(const Offset(-20, 0), const Offset(-10, 0), arcPaint);
    } else {
      canvas.drawCircle(Offset(-15 + readingShift, 0), pupilR, eyePaint);
      canvas.drawCircle(
        Offset(-13.5 + readingShift, -1.5),
        1.5,
        Paint()..color = Colors.white,
      );
    }

    if (_isBlinking) {
      canvas.drawLine(const Offset(10, 0), const Offset(20, 0), arcPaint);
    } else {
      canvas.drawCircle(Offset(15 + readingShift, 0), pupilR, eyePaint);
      canvas.drawCircle(
        Offset(16.5 + readingShift, -1.5),
        1.5,
        Paint()..color = Colors.white,
      );
    }
  }

  /// Dibuja la boca animada al hablar o la expresión fija en reposo.
  void _drawMouth(Canvas canvas) {
    final mouthStroke = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    if (_mood == ProfessorAnimation.warning ||
        _mood == ProfessorAnimation.mindBlown) {
      final r = _isTalking ? 5.5 + math.sin(_time * 18).abs() * 2.8 : 6.4;
      canvas.drawCircle(
        const Offset(0, 20),
        r,
        Paint()..color = const Color(0xFF991B1B),
      );
      return;
    }

    if (_mood == ProfessorAnimation.laughing) {
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(0, 17), width: 22, height: 18),
        0,
        math.pi,
        true,
        Paint()..color = const Color(0xFF991B1B),
      );
      return;
    }

    if (_isTalking) {
      final openH = 4 + (0.5 + 0.5 * math.sin(_time * 20)) * 9;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(0, 20), width: 16, height: openH),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFF991B1B),
      );
      return;
    }

    canvas.drawArc(
      Rect.fromCenter(center: const Offset(0, 16), width: 20, height: 14),
      0.15,
      math.pi - 0.3,
      false,
      mouthStroke,
    );
  }

  /// Dibuja efectos flotantes sobre el profesor (bombilla, `Zzz`, `</>`, cohete, etc.).
  void _drawMoodEffects(Canvas canvas, double w, double h) {
    final baseX = w < 460 ? w * 0.24 : w * 0.26;
    final topY = h * 0.16;

    switch (_mood) {
      case ProfessorAnimation.eureka:
        final bulbCenter = Offset(baseX, topY + math.sin(_time * 5) * 4);
        canvas.drawCircle(
          bulbCenter,
          24,
          Paint()
            ..color = const Color(0xFFFBBF24).withValues(alpha: 0.32)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
        );
        final rayPaint = Paint()
          ..color = const Color(0xFFFDE047)
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 8; i++) {
          final a = _time * 1.6 + i * (math.pi / 4);
          canvas.drawLine(
            bulbCenter + Offset(math.cos(a) * 16, math.sin(a) * 16),
            bulbCenter + Offset(math.cos(a) * 24, math.sin(a) * 24),
            rayPaint,
          );
        }
        canvas.drawCircle(
          bulbCenter,
          12,
          Paint()..color = const Color(0xFFFDE047),
        );
        canvas.drawRect(
          Rect.fromCenter(
            center: bulbCenter + const Offset(0, 13),
            width: 10,
            height: 6,
          ),
          Paint()..color = const Color(0xFF94A3B8),
        );
        break;

      case ProfessorAnimation.thinking:
        _drawFloatingSymbols(canvas, baseX, topY, const ['?', '?', '?'],
            const Color(0xFFC4B5FD));
        break;

      case ProfessorAnimation.coding:
        _drawFloatingSymbols(canvas, baseX, topY, const ['</>', '{ }', '01'],
            const Color(0xFF22D3EE));
        break;

      case ProfessorAnimation.laughing:
        _drawFloatingSymbols(canvas, baseX, topY, const ['JA', 'JA', '!'],
            const Color(0xFFFDBA74));
        break;

      case ProfessorAnimation.sleepy:
        _drawFloatingSymbols(canvas, baseX, topY, const ['Z', 'z', 'z'],
            const Color(0xFFA5B4FC));
        break;

      case ProfessorAnimation.music:
        _drawFloatingSymbols(canvas, baseX, topY, const ['♪', '♫', '♪'],
            const Color(0xFF60A5FA));
        break;

      case ProfessorAnimation.mindBlown:
        // Ondas expansivas concéntricas saliendo de la cabeza.
        for (var i = 0; i < 3; i++) {
          final p = (_time * 1.4 + i * 0.33) % 1.0;
          canvas.drawCircle(
            Offset(baseX, topY + 26),
            14 + p * 54,
            Paint()
              ..color = const Color(0xFFF472B6).withValues(alpha: (1 - p) * 0.7)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3,
          );
        }
        break;

      case ProfessorAnimation.warning:
        final wx = baseX + 54;
        final wy = topY + 14 + math.sin(_time * 10).abs() * -8;
        final tri = Path()
          ..moveTo(wx, wy - 16)
          ..lineTo(wx + 16, wy + 12)
          ..lineTo(wx - 16, wy + 12)
          ..close();
        canvas.drawPath(tri, Paint()..color = const Color(0xFFEF4444));
        final tp = TextPainter(
          text: const TextSpan(
            text: '!',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(wx - tp.width / 2, wy - 9));
        break;

      case ProfessorAnimation.rocket:
        // Mini cohete espacial despegando en bucle continuo.
        final phase = (_time * 0.7) % 1.0;
        final rx = baseX + 68;
        final ry = h * 0.65 - phase * (h * 0.56);
        final flame = Path()
          ..moveTo(rx - 6, ry + 14)
          ..lineTo(rx, ry + 28 + math.sin(_time * 30).abs() * 8)
          ..lineTo(rx + 6, ry + 14)
          ..close();
        canvas.drawPath(flame, Paint()..color = const Color(0xFFF97316));
        final body = Path()
          ..moveTo(rx, ry - 18)
          ..quadraticBezierTo(rx + 12, ry - 2, rx + 9, ry + 14)
          ..lineTo(rx - 9, ry + 14)
          ..quadraticBezierTo(rx - 12, ry - 2, rx, ry - 18)
          ..close();
        canvas.drawPath(body, Paint()..color = const Color(0xFFF8FAFC));
        canvas.drawCircle(
          Offset(rx, ry - 1),
          4.5,
          Paint()..color = const Color(0xFF38BDF8),
        );
        break;

      case ProfessorAnimation.meditating:
        // Auras zen concéntricas tranquilas alrededor del profesor.
        for (var i = 0; i < 3; i++) {
          final p = (_time * 0.8 + i * 0.33) % 1.0;
          canvas.drawCircle(
            Offset(baseX, h * 0.54),
            24 + p * 62,
            Paint()
              ..color = const Color(0xFFA855F7).withValues(alpha: (1 - p) * 0.45)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.2,
          );
        }
        break;

      case ProfessorAnimation.tasting:
        _drawFloatingSymbols(
          canvas,
          baseX,
          topY,
          const ['★', '♥', '★'],
          const Color(0xFFFBBF24),
        );
        break;

      case ProfessorAnimation.robot:
        _drawFloatingSymbols(
          canvas,
          baseX,
          topY,
          const ['01', '10', '01'],
          const Color(0xFF22D3EE),
        );
        break;

      case ProfessorAnimation.wizard:
        _drawFloatingSymbols(
          canvas,
          baseX,
          topY,
          const ['✦', '✧', '✦'],
          const Color(0xFFE879F9),
        );
        break;

      case ProfessorAnimation.withMemiWave:
      case ProfessorAnimation.withMemiExplain:
      case ProfessorAnimation.withMemiCelebrate:
      case ProfessorAnimation.withMemiAlert:
      case ProfessorAnimation.withMemiMagic:
        // Dibujamos en vivo a nuestra mascota holográfica Memi acompañando al Profesor Memo!
        _drawMemiAssistant(canvas, w, h);
        break;

      case ProfessorAnimation.dj:
        _drawFloatingSymbols(
          canvas,
          baseX,
          topY,
          const ['♪', '♫', '★'],
          const Color(0xFFA855F7),
        );
        break;

      default:
        break;
    }
  }

  /// Dibuja en vivo a la mascota **Memi** (cubo holográfico LED) flotando
  /// junto al Profesor Memo durante las 5 animaciones colaborativas `withMemi*`.
  void _drawMemiAssistant(Canvas canvas, double w, double h) {
    final scale = (h / 270).clamp(0.65, 1.15);
    final mx = (w < 460 ? w * 0.41 : w * 0.40) + math.sin(_time * 2.2) * 5;
    final my = h * 0.56 + math.sin(_time * 4.2) * 9;
    final accent = _mood.color;

    canvas.save();
    canvas.translate(mx, my);
    canvas.scale(scale, scale);

    if (_mood == ProfessorAnimation.withMemiExplain) {
      final beam = Path()
        ..moveTo(22, -4)
        ..lineTo(82, -38)
        ..lineTo(82, 26)
        ..close();
      canvas.drawPath(
        beam,
        Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.22),
      );
    }

    canvas.drawLine(
      const Offset(0, -18),
      Offset(math.sin(_time * 5) * 3, -30),
      Paint()
        ..color = accent
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(math.sin(_time * 5) * 3, -31),
      4.5,
      Paint()..color = const Color(0xFFFDE047),
    );

    final cube = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 42, height: 36),
      const Radius.circular(11),
    );
    canvas.drawRRect(
      cube,
      Paint()
        ..shader = LinearGradient(
          colors: [accent, Color.lerp(accent, const Color(0xFF1E1B4B), 0.35)!],
        ).createShader(cube.outerRect),
    );
    canvas.drawRRect(
      cube,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.7),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 1), width: 32, height: 22),
        const Radius.circular(7),
      ),
      Paint()..color = const Color(0xFF0F172A),
    );

    final ledColor = _mood == ProfessorAnimation.withMemiAlert
        ? const Color(0xFFFB7185)
        : const Color(0xFF38BDF8);
    final ledPaint = Paint()..color = ledColor;
    final ledStroke = Paint()
      ..color = ledColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    if (_mood == ProfessorAnimation.withMemiCelebrate) {
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(-7, 0), width: 8, height: 6),
        math.pi,
        math.pi,
        false,
        ledStroke,
      );
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(7, 0), width: 8, height: 6),
        math.pi,
        math.pi,
        false,
        ledStroke,
      );
    } else {
      canvas.drawCircle(const Offset(-7, -1), 3.2, ledPaint);
      canvas.drawCircle(const Offset(7, -1), 3.2, ledPaint);
    }

    canvas.drawArc(
      Rect.fromCenter(center: const Offset(0, 5), width: 12, height: 7),
      0.2,
      math.pi - 0.4,
      false,
      ledStroke,
    );

    if (_mood == ProfessorAnimation.withMemiWave) {
      canvas.drawCircle(
        Offset(26, -6 + math.sin(_time * 12) * 5),
        5,
        Paint()..color = const Color(0xFFFDE047),
      );
    } else if (_mood == ProfessorAnimation.withMemiMagic) {
      final ox = math.cos(_time * 4) * 28;
      final oy = math.sin(_time * 4) * 20;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(ox, oy), width: 11, height: 14),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFFFDE047),
      );
    } else if (_mood == ProfessorAnimation.withMemiAlert) {
      final tp = TextPainter(
        text: const TextSpan(
          text: '!',
          style: TextStyle(
            color: Color(0xFFFB7185),
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, const Offset(20, -28));
    }

    canvas.restore();
  }

  /// Helper reutilizable para dibujar símbolos flotantes animados sobre el profesor.
  void _drawFloatingSymbols(
    Canvas canvas,
    double baseX,
    double topY,
    List<String> symbols,
    Color color,
  ) {
    for (var i = 0; i < symbols.length; i++) {
      final phase = _time * 2.4 + i * 1.3;
      final sx = baseX - 34 + i * 32.0 + math.sin(phase) * 5;
      final sy = topY + 4 + math.cos(phase) * 7;
      final tp = TextPainter(
        text: TextSpan(
          text: symbols[i],
          style: TextStyle(
            color: color.withValues(alpha: 0.9),
            fontSize: 16 + (i == 1 ? 5 : 0),
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(sx, sy));
    }
  }

  /// Renderiza todas las partículas activas de confeti y destellos.
  void _drawConfetti(Canvas canvas) {
    for (final p in _confetti) {
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rotation);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.6,
          ),
          const Radius.circular(1.5),
        ),
        Paint()..color = p.color,
      );
      canvas.restore();
    }
  }
}
