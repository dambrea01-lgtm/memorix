/// Icono vectorial representativo de la marca **Memorix**.
library;

import 'package:flutter/material.dart';

/// Logotipo vectorial de **Memorix** inspirado en un cubo de memoria con
/// tarjeta luminosa y chispa de aprendizaje.
///
/// Escala con nitidez absoluta a cualquier [size] (cabecera, barra lateral,
/// pantalla de inicio de sesión o diálogos de confirmación).
class MemorixLogo extends StatelessWidget {
  /// Crea el logotipo de Memorix con un tamaño cuadrado de [size] píxeles.
  const MemorixLogo({
    super.key,
    this.size = 44,
    this.showShadow = true,
  });

  /// Ancho y alto del icono en píxeles lógicos.
  final double size;

  /// Si es `true`, añade una sombra suave índigo bajo el contenedor.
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
            Color(0xFF7C3AED),
            Color(0xFF6C63FF),
            Color(0xFF0EA5E9),
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.34),
                  blurRadius: size * 0.34,
                  offset: Offset(0, size * 0.14),
                ),
              ]
            : null,
      ),
      child: CustomPaint(
        painter: _MemorixLogoPainter(),
      ),
    );
  }
}

/// Pintor vectorial del emblema de Memorix (tarjetas apiladas + letra M + chispa).
class _MemorixLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Tarjeta trasera ligeramente girada para transmitir dinamismo de flashcards.
    canvas.save();
    canvas.translate(w * 0.5, h * 0.52);
    canvas.rotate(-0.14);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w * 0.58, height: h * 0.56),
        Radius.circular(w * 0.11),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.24),
    );
    canvas.restore();

    // Tarjeta principal frontal blanca translúcida.
    final frontCard = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.54),
        width: w * 0.62,
        height: h * 0.58,
      ),
      Radius.circular(w * 0.13),
    );
    canvas.drawRRect(
      frontCard,
      Paint()..color = Colors.white.withValues(alpha: 0.94),
    );

    // Letra 'M' geométrica en degradado índigo dentro de la tarjeta.
    final mPath = Path()
      ..moveTo(w * 0.31, h * 0.69)
      ..lineTo(w * 0.31, h * 0.40)
      ..lineTo(w * 0.50, h * 0.57)
      ..lineTo(w * 0.69, h * 0.40)
      ..lineTo(w * 0.69, h * 0.69);

    canvas.drawPath(
      mPath,
      Paint()
        ..color = const Color(0xFF4F46E5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.095
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Chispa dorada superior simbolizando el recuerdo instantáneo.
    final cx = w * 0.78;
    final cy = h * 0.22;
    final r = w * 0.11;
    final spark = Path()
      ..moveTo(cx, cy - r)
      ..quadraticBezierTo(cx, cy, cx + r, cy)
      ..quadraticBezierTo(cx, cy, cx, cy + r)
      ..quadraticBezierTo(cx, cy, cx - r, cy)
      ..quadraticBezierTo(cx, cy, cx, cy - r)
      ..close();
    canvas.drawPath(spark, Paint()..color = const Color(0xFFFDE047));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
