import 'dart:math' as math;
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../models/school_lesson.dart';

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

/// Interactive Flutter Flame classroom stage starring Prof. Memo.
/// Renders modern vector animations, a dynamic smartboard, props, and particle FX.
class ProfessorClassroomGame extends FlameGame with TapCallbacks {
  ProfessorClassroomGame({
    ProfessorAnimation initialMood = ProfessorAnimation.greeting,
    String initialBoardTitle = 'MEMORIX ESCUELA',
    Color accentColor = const Color(0xFF6C63FF),
  })  : _mood = initialMood,
        _boardTitle = initialBoardTitle,
        _accentColor = accentColor;

  ProfessorAnimation _mood;
  String _boardTitle;
  Color _accentColor;
  bool _isTalking = true;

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
    _sparkles = List.generate(
      14,
      (i) => _AmbientSparkle(
        rx: (i * 0.073 + 0.05) % 0.94,
        ry: (i * 0.137 + 0.08) % 0.72,
        radius: 2.2 + (i % 4) * 1.1,
        speed: 0.7 + (i % 3) * 0.45,
        phase: i * 1.1,
      ),
    );
    if (_mood == ProfessorAnimation.celebrating ||
        _mood == ProfessorAnimation.greeting) {
      _spawnBurst(count: 24);
    }
  }

  void updateState({
    required ProfessorAnimation mood,
    required String boardTitle,
    required bool isTalking,
    Color? accentColor,
  }) {
    final moodChanged = mood != _mood;
    _mood = mood;
    _boardTitle = boardTitle.trim().isEmpty ? 'MEMORIX ESCUELA' : boardTitle.trim();
    _isTalking = isTalking;
    if (accentColor != null) {
      _accentColor = accentColor;
    }
    if (moodChanged) {
      _moodTime = 0;
      _tapBounce = 1.0;
      if (mood == ProfessorAnimation.celebrating) {
        _spawnBurst(count: 42);
      } else if (mood == ProfessorAnimation.eureka ||
          mood == ProfessorAnimation.greeting) {
        _spawnBurst(count: 18);
      }
    }
  }

  void setTalking(bool talking) {
    _isTalking = talking;
  }

  @override
  void onTapDown(TapDownEvent event) {
    super.onTapDown(event);
    _tapBounce = 1.0;
    _spawnBurst(count: 14, originX: event.localPosition.x, originY: event.localPosition.y);
  }

  void _spawnBurst({int count = 20, double? originX, double? originY}) {
    final w = size.x > 0 ? size.x : 600.0;
    final h = size.y > 0 ? size.y : 300.0;
    final ox = originX ?? w * 0.28;
    final oy = originY ?? h * 0.45;
    const palette = [
      Color(0xFF6C63FF),
      Color(0xFF34D399),
      Color(0xFFFBBF24),
      Color(0xFF38BDF8),
      Color(0xFFF472B6),
      Color(0xFFFFFFFF),
    ];
    for (var i = 0; i < count; i++) {
      final angle = -math.pi * _rng.nextDouble();
      final speed = 70 + _rng.nextDouble() * 170;
      _confetti.add(
        _ConfettiParticle(
          x: ox + (_rng.nextDouble() - 0.5) * 30,
          y: oy + (_rng.nextDouble() - 0.5) * 20,
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed - 40,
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
    final clampedDt = dt.clamp(0.0, 0.05);
    _time += clampedDt;
    _moodTime += clampedDt;
    if (_tapBounce > 0) {
      _tapBounce = (_tapBounce - clampedDt * 3.2).clamp(0.0, 1.0);
    }

    // Natural eye blinking
    _blinkTimer += clampedDt;
    if (!_isBlinking && _blinkTimer > 3.1) {
      _isBlinking = true;
      _blinkTimer = 0;
    } else if (_isBlinking && _blinkTimer > 0.14) {
      _isBlinking = false;
      _blinkTimer = 0;
    }

    // Continuous celebration confetti
    if (_mood == ProfessorAnimation.celebrating &&
        _confetti.length < 36 &&
        _rng.nextDouble() < 0.25) {
      final w = size.x > 0 ? size.x : 600.0;
      _spawnBurst(count: 3, originX: w * (0.15 + _rng.nextDouble() * 0.7), originY: 16);
    }

    // Update particles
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

  void _drawBackdrop(Canvas canvas, double w, double h) {
    final bgRect = Rect.fromLTWH(0, 0, w, h);
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF0F172A),
          Color.lerp(const Color(0xFF1E1B4B), _mood.color, 0.22)!,
          const Color(0xFF111827),
        ],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    // Subtle radial spotlight behind professor
    final spotlightCenter = Offset(w * 0.27, h * 0.56);
    final spotlightPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          _mood.color.withValues(alpha: 0.28),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: spotlightCenter, radius: h * 0.72));
    canvas.drawCircle(spotlightCenter, h * 0.72, spotlightPaint);

    // Floating ambient sparkles
    for (final s in _sparkles) {
      final yOffset = math.sin(_time * s.speed + s.phase) * 8;
      final alpha = 0.16 + 0.18 * (0.5 + 0.5 * math.sin(_time * s.speed * 1.4 + s.phase));
      final p = Paint()..color = Colors.white.withValues(alpha: alpha);
      canvas.drawCircle(Offset(w * s.rx, h * s.ry + yOffset), s.radius, p);
    }
  }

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

    // Glow border
    final glowPaint = Paint()
      ..color = _mood.color.withValues(alpha: 0.24)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawRRect(boardRect, glowPaint);

    // Board surface
    final surfacePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF17253B), Color(0xFF0E1729)],
      ).createShader(boardRect.outerRect);
    canvas.drawRRect(boardRect, surfacePaint);

    // Subtle grid lines
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..strokeWidth = 1;
    const step = 22.0;
    for (var x = boardLeft + step; x < boardRight; x += step) {
      canvas.drawLine(Offset(x, boardTop + 8), Offset(x, boardBottom - 8), gridPaint);
    }
    for (var y = boardTop + step; y < boardBottom; y += step) {
      canvas.drawLine(Offset(boardLeft + 8, y), Offset(boardRight - 8, y), gridPaint);
    }

    // Frame stroke
    final framePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = _mood.color.withValues(alpha: 0.65);
    canvas.drawRRect(boardRect, framePaint);

    // Top window dots
    const dotColors = [Color(0xFFEF4444), Color(0xFFF59E0B), Color(0xFF10B981)];
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(boardLeft + 18 + i * 13, boardTop + 16),
        3.5,
        Paint()..color = dotColors[i].withValues(alpha: 0.85),
      );
    }

    // Live audio/teaching waveform bars on smartboard bottom
    final barCount = ((boardRight - boardLeft - 40) / 14).floor().clamp(6, 18);
    final barBaseY = boardBottom - 16;
    for (var i = 0; i < barCount; i++) {
      final amp = _isTalking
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

    // Board title text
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
    final textOffset = Offset(
      boardLeft + (boardRight - boardLeft - tp.width) / 2,
      boardTop + (boardBottom - boardTop - tp.height) / 2 - 6,
    );
    tp.paint(canvas, textOffset);

    // Laser pointer dot when explaining
    if (_mood == ProfessorAnimation.explaining) {
      final lx = boardLeft +
          (boardRight - boardLeft) * (0.28 + 0.44 * (0.5 + 0.5 * math.sin(_time * 2.4)));
      final ly = boardTop +
          (boardBottom - boardTop) * (0.38 + 0.22 * math.cos(_time * 3.1));
      canvas.drawCircle(
        Offset(lx, ly),
        9,
        Paint()
          ..color = const Color(0xFF38BDF8).withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(Offset(lx, ly), 3.8, Paint()..color = const Color(0xFF7DD3FC));
    }
  }

  void _drawDesk(Canvas canvas, double w, double h) {
    final deskY = h * 0.80;
    final deskRect = Rect.fromLTWH(0, deskY, w, h - deskY);
    final deskPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
      ).createShader(deskRect);
    canvas.drawRect(deskRect, deskPaint);

    // Desk accent top trim
    canvas.drawRect(
      Rect.fromLTWH(0, deskY, w, 3),
      Paint()..color = _accentColor.withValues(alpha: 0.45),
    );

    // Decorative mini book stack on right side of desk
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

  void _drawProfessor(Canvas canvas, double w, double h) {
    final scale = (h / 270).clamp(0.68, 1.25);
    final baseX = w < 460 ? w * 0.24 : w * 0.26;
    final deskY = h * 0.80;

    // Motion calculations based on mood
    double bounceY = math.sin(_time * 3.0) * 3.5;
    double headTilt = math.sin(_time * 1.8) * 0.035;
    double jitterX = 0;

    switch (_mood) {
      case ProfessorAnimation.greeting:
        bounceY = -math.sin(_time * 6.0).abs() * 11;
        headTilt = math.sin(_time * 4.0) * 0.08;
        break;
      case ProfessorAnimation.explaining:
        bounceY = math.sin(_time * 4.0) * 3.0;
        headTilt = 0.05 + math.sin(_time * 2.5) * 0.04;
        break;
      case ProfessorAnimation.eureka:
        bounceY = -math.sin(_moodTime * 6.5).abs() * 14 * math.exp(-_moodTime * 0.35) +
            math.sin(_time * 4.0) * 3;
        headTilt = -0.05;
        break;
      case ProfessorAnimation.thinking:
        bounceY = math.sin(_time * 2.0) * 2.0;
        headTilt = -0.14 + math.sin(_time * 1.6) * 0.05;
        break;
      case ProfessorAnimation.warning:
        jitterX = math.sin(_time * 36) * 2.4;
        bounceY = -math.sin(_time * 8.0).abs() * 5;
        headTilt = math.sin(_time * 12) * 0.07;
        break;
      case ProfessorAnimation.coffee:
        bounceY = math.sin(_time * 1.8) * 2.5;
        headTilt = math.sin(_time * 1.2) * 0.05;
        break;
      case ProfessorAnimation.celebrating:
        bounceY = -math.sin(_time * 7.2).abs() * 16;
        headTilt = math.sin(_time * 5.0) * 0.1;
        break;
    }

    // Extra playful hop when tapped or switching moods
    final tapLift = math.sin(_tapBounce * math.pi) * 16;

    canvas.save();
    canvas.translate(baseX + jitterX, deskY + bounceY - tapLift);
    canvas.scale(scale, scale);

    // Shadow on desk
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, -bounceY + tapLift + 4), width: 112, height: 14),
      Paint()..color = Colors.black.withValues(alpha: 0.32),
    );

    // Torso (modern indigo cardigan + white shirt + coral bowtie)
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
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF4F46E5), Color(0xFF312E81)],
        ).createShader(bodyPath.outerRect),
    );

    // Crisp white shirt V-collar
    final collar = Path()
      ..moveTo(-16, -74)
      ..lineTo(0, -40)
      ..lineTo(16, -74)
      ..close();
    canvas.drawPath(collar, Paint()..color = const Color(0xFFF8FAFC));

    // Coral bowtie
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
    canvas.drawCircle(const Offset(0, -60), 4, Paint()..color = const Color(0xFFFB7185));

    // Pocket badge
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(16, -44, 18, 12),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF818CF8).withValues(alpha: 0.55),
    );

    // Arms (animated per mood)
    _drawArms(canvas);

    // Neck
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-11, -86, 22, 18),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFF3C6A5),
    );

    // Head group (rotates with headTilt)
    canvas.save();
    canvas.translate(0, -118);
    canvas.rotate(headTilt);
    _drawHead(canvas);
    canvas.restore();

    canvas.restore();
  }

  void _drawArms(Canvas canvas) {
    final sleevePaint = Paint()
      ..color = const Color(0xFF4338CA)
      ..strokeWidth = 17
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final handPaint = Paint()..color = const Color(0xFFFBD3B6);

    switch (_mood) {
      case ProfessorAnimation.greeting:
        // Left resting, right waving high!
        canvas.drawLine(const Offset(-38, -56), const Offset(-52, -24), sleevePaint);
        canvas.drawCircle(const Offset(-52, -22), 9, handPaint);

        final wave = math.sin(_time * 11) * 16;
        final handPos = Offset(58 + wave * 0.6, -104 + wave.abs() * 0.2);
        canvas.drawLine(const Offset(36, -56), handPos, sleevePaint);
        canvas.drawCircle(handPos, 9.5, handPaint);
        break;

      case ProfessorAnimation.explaining:
        // Left resting, right holding pointer toward smartboard
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -24), sleevePaint);
        canvas.drawCircle(const Offset(-48, -22), 9, handPaint);

        final pointY = -72 + math.sin(_time * 4.5) * 8;
        final handPos = Offset(62, pointY);
        canvas.drawLine(const Offset(36, -56), handPos, sleevePaint);
        // Sleek pointer stick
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
        // Left resting, right hand up to chin
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);

        final chinPos = Offset(14, -84 + math.sin(_time * 3) * 2);
        canvas.drawLine(const Offset(36, -56), const Offset(48, -42), sleevePaint);
        canvas.drawLine(const Offset(48, -42), chinPos, sleevePaint);
        canvas.drawCircle(chinPos, 9, handPaint);
        break;

      case ProfessorAnimation.celebrating:
      case ProfessorAnimation.eureka:
        // Both arms raised high!
        final lift = math.sin(_time * 9) * 8;
        final lHand = Offset(-56, -104 + lift);
        final rHand = Offset(56, -104 - lift);
        canvas.drawLine(const Offset(-36, -56), lHand, sleevePaint);
        canvas.drawLine(const Offset(36, -56), rHand, sleevePaint);
        canvas.drawCircle(lHand, 9.5, handPaint);
        canvas.drawCircle(rHand, 9.5, handPaint);
        break;

      case ProfessorAnimation.warning:
        // Hands raised in comedic panic beside cheeks
        final shake = math.sin(_time * 28) * 3;
        final lHand = Offset(-46 + shake, -78);
        final rHand = Offset(46 - shake, -78);
        canvas.drawLine(const Offset(-36, -56), lHand, sleevePaint);
        canvas.drawLine(const Offset(36, -56), rHand, sleevePaint);
        canvas.drawCircle(lHand, 9, handPaint);
        canvas.drawCircle(rHand, 9, handPaint);
        break;

      case ProfessorAnimation.coffee:
        // Left resting, right holding steaming coffee mug
        canvas.drawLine(const Offset(-38, -56), const Offset(-48, -22), sleevePaint);
        canvas.drawCircle(const Offset(-48, -20), 9, handPaint);

        final mugY = -48 + math.sin(_time * 2.2) * 3;
        final handPos = Offset(48, mugY);
        canvas.drawLine(const Offset(36, -56), handPos, sleevePaint);
        // Mug body
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(44, mugY - 14, 24, 24),
            const Radius.circular(6),
          ),
          Paint()..color = const Color(0xFF10B981),
        );
        // Mug handle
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
        // Rising steam waves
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
    }
  }

  void _drawHead(Canvas canvas) {
    // Ears
    final skinPaint = Paint()..color = const Color(0xFFFBD3B6);
    canvas.drawCircle(const Offset(-36, 4), 9, skinPaint);
    canvas.drawCircle(const Offset(36, 4), 9, skinPaint);

    // Head oval
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 72, height: 76),
        const Radius.circular(34),
      ),
      skinPaint,
    );

    // Rosy cheeks
    final cheekPaint = Paint()..color = const Color(0xFFF472B6).withValues(alpha: 0.25);
    canvas.drawOval(const Rect.fromLTWH(-28, 10, 13, 8), cheekPaint);
    canvas.drawOval(const Rect.fromLTWH(15, 10, 13, 8), cheekPaint);

    // Stylish dark hair + bouncy goofy tuft on top
    final hairPaint = Paint()..color = const Color(0xFF1E293B);
    final hairPath = Path()
      ..moveTo(-36, -6)
      ..quadraticBezierTo(-38, -42, 0, -43)
      ..quadraticBezierTo(38, -42, 36, -6)
      ..quadraticBezierTo(20, -24, 0, -20)
      ..quadraticBezierTo(-20, -24, -36, -6)
      ..close();
    canvas.drawPath(hairPath, hairPaint);

    // Bouncy hair tuft
    final tuftSway = math.sin(_time * 6) * 4;
    final tuft = Path()
      ..moveTo(-4, -40)
      ..quadraticBezierTo(4 + tuftSway, -58, 14 + tuftSway, -46)
      ..quadraticBezierTo(6, -42, 2, -38)
      ..close();
    canvas.drawPath(tuft, hairPaint);

    // Eyes
    _drawEyes(canvas);

    // Modern round glasses (tilted comically in warning mood!)
    canvas.save();
    if (_mood == ProfessorAnimation.warning) {
      canvas.rotate(-0.08);
    }
    final glassFill = Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.14);
    final glassFrame = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    canvas.drawCircle(const Offset(-15, 0), 13, glassFill);
    canvas.drawCircle(const Offset(15, 0), 13, glassFill);
    canvas.drawCircle(const Offset(-15, 0), 13, glassFrame);
    canvas.drawCircle(const Offset(15, 0), 13, glassFrame);
    canvas.drawLine(const Offset(-2, 0), const Offset(2, 0), glassFrame);

    // Anime lens glare on eureka!
    if (_mood == ProfessorAnimation.eureka) {
      final shine = Paint()
        ..color = Colors.white.withValues(alpha: 0.78)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(-21, -5), const Offset(-11, 5), shine);
      canvas.drawLine(const Offset(9, -5), const Offset(19, 5), shine);
    }
    canvas.restore();

    // Eyebrows
    final browPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    if (_mood == ProfessorAnimation.warning) {
      canvas.drawLine(const Offset(-23, -16), const Offset(-9, -21), browPaint);
      canvas.drawLine(const Offset(9, -21), const Offset(23, -16), browPaint);
    } else if (_mood == ProfessorAnimation.thinking) {
      canvas.drawLine(const Offset(-23, -17), const Offset(-9, -17), browPaint);
      canvas.drawLine(const Offset(9, -21), const Offset(23, -18), browPaint);
    } else {
      canvas.drawLine(const Offset(-23, -17), const Offset(-9, -19), browPaint);
      canvas.drawLine(const Offset(9, -19), const Offset(23, -17), browPaint);
    }

    // Animated talking mouth
    _drawMouth(canvas);

    // Comedic sweat-drop in warning mood
    if (_mood == ProfessorAnimation.warning) {
      final dropY = -16 + ((_time * 24) % 24);
      final dropPath = Path()
        ..moveTo(29, dropY)
        ..quadraticBezierTo(34, dropY + 8, 29, dropY + 12)
        ..quadraticBezierTo(24, dropY + 8, 29, dropY)
        ..close();
      canvas.drawPath(dropPath, Paint()..color = const Color(0xFF38BDF8));
    }
  }

  void _drawEyes(Canvas canvas) {
    final eyePaint = Paint()..color = const Color(0xFF0F172A);
    final arcPaint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    if (_mood == ProfessorAnimation.celebrating ||
        _mood == ProfessorAnimation.coffee) {
      // Happy crescent eyes ^ ^
      canvas.drawArc(
        Rect.fromCenter(center: Offset(-15, 2), width: 12, height: 10),
        math.pi,
        math.pi,
        false,
        arcPaint,
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(15, 2), width: 12, height: 10),
        math.pi,
        math.pi,
        false,
        arcPaint,
      );
      return;
    }

    final winkLeft = _mood == ProfessorAnimation.greeting &&
        math.sin(_time * 2.5) > 0.7;

    if (_isBlinking || winkLeft) {
      canvas.drawLine(const Offset(-20, 0), const Offset(-10, 0), arcPaint);
    } else {
      final pupilR = _mood == ProfessorAnimation.warning ? 5.2 : 4.2;
      canvas.drawCircle(const Offset(-15, 0), pupilR, eyePaint);
      canvas.drawCircle(const Offset(-13.5, -1.5), 1.5, Paint()..color = Colors.white);
    }

    if (_isBlinking) {
      canvas.drawLine(const Offset(10, 0), const Offset(20, 0), arcPaint);
    } else {
      final pupilR = _mood == ProfessorAnimation.warning ? 5.2 : 4.2;
      canvas.drawCircle(const Offset(15, 0), pupilR, eyePaint);
      canvas.drawCircle(const Offset(16.5, -1.5), 1.5, Paint()..color = Colors.white);
    }
  }

  void _drawMouth(Canvas canvas) {
    final mouthStroke = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    if (_mood == ProfessorAnimation.warning) {
      // Surprised 'O' mouth
      final r = _isTalking ? 5.5 + math.sin(_time * 18).abs() * 2.5 : 6.0;
      canvas.drawCircle(
        const Offset(0, 20),
        r,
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

    // Idle smile
    canvas.drawArc(
      Rect.fromCenter(center: Offset(0, 16), width: 20, height: 14),
      0.15,
      math.pi - 0.3,
      false,
      mouthStroke,
    );
  }

  void _drawMoodEffects(Canvas canvas, double w, double h) {
    final baseX = w < 460 ? w * 0.24 : w * 0.26;
    final topY = h * 0.16;

    if (_mood == ProfessorAnimation.eureka) {
      // Glowing lightbulb with rotating sun rays above head
      final bulbCenter = Offset(baseX, topY + math.sin(_time * 5) * 4);
      canvas.drawCircle(
        bulbCenter,
        24,
        Paint()
          ..color = const Color(0xFFFBBF24).withValues(alpha: 0.32)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
      // Rays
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
      canvas.drawCircle(bulbCenter, 12, Paint()..color = const Color(0xFFFDE047));
      canvas.drawRect(
        Rect.fromCenter(center: bulbCenter + const Offset(0, 13), width: 10, height: 6),
        Paint()..color = const Color(0xFF94A3B8),
      );
    } else if (_mood == ProfessorAnimation.thinking) {
      // Floating question marks
      for (var i = 0; i < 3; i++) {
        final phase = _time * 2.2 + i * 1.4;
        final qx = baseX - 28 + i * 28.0 + math.sin(phase) * 5;
        final qy = topY + 6 + math.cos(phase) * 6;
        final tp = TextPainter(
          text: TextSpan(
            text: '?',
            style: TextStyle(
              color: const Color(0xFFC4B5FD).withValues(alpha: 0.85),
              fontSize: 18 + (i == 1 ? 6 : 0),
              fontWeight: FontWeight.w900,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(qx, qy));
      }
    } else if (_mood == ProfessorAnimation.warning) {
      // Bouncing warning badge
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
    }
  }

  void _drawConfetti(Canvas canvas) {
    for (final p in _confetti) {
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rotation);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6),
          const Radius.circular(1.5),
        ),
        Paint()..color = p.color,
      );
      canvas.restore();
    }
  }
}
