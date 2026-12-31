/// Icono vectorial representativo de la marca **Memorix** basado en la cabeza
/// robótica de **Memi**, nuestra mascota oficial.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Logotipo vectorial oficial de **Memorix** con la cabecita robótica de
/// **Memi** (cubo-robot con antena dorada, visor oscuro y sonrisa LED cian).
///
/// Coincide visualmente con el icono de aplicación instalado en Android (`.apk`),
/// Windows (`.exe`), Web, macOS e iOS, escalando con total nitidez a cualquier
/// [size].
class MemorixLogo extends StatelessWidget {
  /// Crea el logotipo oficial de Memorix con un tamaño cuadrado de [size] px.
  const MemorixLogo({
    super.key,
    this.size = 44,
    this.showShadow = true,
  });

  /// Ancho y alto del icono en píxeles lógicos.
  final double size;

  /// Si es `true`, añade un brillo/sombra índigo suave bajo el icono.
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF4F46E5),
            Color(0xFF6D28D9),
            Color(0xFF0EA5E9),
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.27),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.36),
                  blurRadius: size * 0.36,
                  offset: Offset(0, size * 0.14),
                ),
              ]
            : null,
      ),
      child: CustomPaint(
        painter: _MemorixMemiHeadLogoPainter(),
      ),
    );
  }
}

/// Pintor vectorial del emblema oficial de Memorix: la cabeza robótica de Memi.
class _MemorixMemiHeadLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Resplandor ambiental suave detrás de la cabeza de Memi.
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.55),
      w * 0.38,
      Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.20),
    );

    // Antena superior con bombillita dorada brillante.
    final antennaTop = Offset(w * 0.5, h * 0.15);
    canvas.drawLine(
      Offset(w * 0.5, h * 0.30),
      antennaTop,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.90)
        ..strokeWidth = w * 0.048
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      antennaTop,
      w * 0.095,
      Paint()..color = const Color(0xFFFDE047).withValues(alpha: 0.32),
    );
    canvas.drawCircle(
      antennaTop,
      w * 0.062,
      Paint()..color = const Color(0xFFFDE047),
    );

    // Pernos laterales robóticos (orejitas metálicas luminosas).
    final boltPaint = Paint()..color = const Color(0xFFC4B5FD);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.15, h * 0.57),
          width: w * 0.08,
          height: h * 0.17,
        ),
        Radius.circular(w * 0.04),
      ),
      boltPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.85, h * 0.57),
          width: w * 0.08,
          height: h * 0.17,
        ),
        Radius.circular(w * 0.04),
      ),
      boltPaint,
    );

    // Cabeza cúbica redondeada de Memi con degradado metálico-índigo.
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.57),
        width: w * 0.66,
        height: h * 0.52,
      ),
      Radius.circular(w * 0.16),
    );
    canvas.drawRRect(
      headRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFEEF2FF),
            Color(0xFFC7D2FE),
          ],
        ).createShader(headRect.outerRect),
    );
    canvas.drawRRect(
      headRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.032
        ..color = Colors.white.withValues(alpha: 0.9),
    );

    // Visor frontal LED oscuro de alto contraste.
    final visorRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.58),
        width: w * 0.52,
        height: h * 0.36,
      ),
      Radius.circular(w * 0.10),
    );
    canvas.drawRRect(visorRect, Paint()..color = const Color(0xFF0F172A));

    // Ojos LED cian con pequeño destello blanco.
    final ledPaint = Paint()..color = const Color(0xFF38BDF8);
    final glintPaint = Paint()..color = Colors.white.withValues(alpha: 0.9);
    canvas.drawCircle(Offset(w * 0.39, h * 0.54), w * 0.056, ledPaint);
    canvas.drawCircle(Offset(w * 0.61, h * 0.54), w * 0.056, ledPaint);
    canvas.drawCircle(Offset(w * 0.375, h * 0.52), w * 0.018, glintPaint);
    canvas.drawCircle(Offset(w * 0.595, h * 0.52), w * 0.018, glintPaint);

    // Sonrisa LED luminosa.
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.62),
        width: w * 0.18,
        height: h * 0.11,
      ),
      0.15,
      math.pi - 0.3,
      false,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.042
        ..strokeCap = StrokeCap.round,
    );

    // Mejillas rosadas simpáticas.
    final cheekPaint = Paint()
      ..color = const Color(0xFFF472B6).withValues(alpha: 0.55);
    canvas.drawCircle(Offset(w * 0.31, h * 0.64), w * 0.032, cheekPaint);
    canvas.drawCircle(Offset(w * 0.69, h * 0.64), w * 0.032, cheekPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
