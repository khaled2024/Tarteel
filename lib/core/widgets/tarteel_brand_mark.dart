import 'package:flutter/material.dart';

/// Vector emblem matching Tarteel's app icon:
/// Two open Mushaf pages rising into a calm golden Mihrab arch framing
/// three serene vertical recitation bars.
class TarteelBrandMark extends StatelessWidget {
  final double size;
  final bool withContainer;

  const TarteelBrandMark({
    super.key,
    this.size = 40,
    this.withContainer = true,
  });

  @override
  Widget build(BuildContext context) {
    final mark = CustomPaint(
      size: Size.square(withContainer ? size * 0.68 : size),
      painter: _TarteelEmblemPainter(),
    );

    if (!withContainer) return mark;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF173D35),
            Color(0xFF0D2420),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D2420).withValues(alpha: 0.22),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: mark,
    );
  }
}

class _TarteelEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final goldPaint = Paint()
      ..color = const Color(0xFFD8B37B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Mihrab arch
    final arch = Path()
      ..moveTo(w * 0.24, h * 0.66)
      ..lineTo(w * 0.24, h * 0.42)
      ..quadraticBezierTo(w * 0.24, h * 0.22, w * 0.50, h * 0.10)
      ..quadraticBezierTo(w * 0.76, h * 0.22, w * 0.76, h * 0.42)
      ..lineTo(w * 0.76, h * 0.66);
    canvas.drawPath(arch, goldPaint);

    // Three harmonic recitation waves inside the arch
    final wavePaint = Paint()
      ..color = const Color(0xFFD8B37B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.065
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(w * 0.39, h * 0.38), Offset(w * 0.39, h * 0.51), wavePaint);
    canvas.drawLine(Offset(w * 0.50, h * 0.30), Offset(w * 0.50, h * 0.57), wavePaint);
    canvas.drawLine(Offset(w * 0.61, h * 0.38), Offset(w * 0.61, h * 0.51), wavePaint);

    // Open Mushaf pages (ivory & sage)
    final ivoryPaint = Paint()
      ..color = const Color(0xFFF6F0E4)
      ..style = PaintingStyle.fill;

    final leftWing = Path()
      ..moveTo(w * 0.50, h * 0.88)
      ..quadraticBezierTo(w * 0.37, h * 0.70, w * 0.10, h * 0.62)
      ..quadraticBezierTo(w * 0.20, h * 0.80, w * 0.50, h * 0.88)
      ..close();

    final rightWing = Path()
      ..moveTo(w * 0.50, h * 0.88)
      ..quadraticBezierTo(w * 0.63, h * 0.70, w * 0.90, h * 0.62)
      ..quadraticBezierTo(w * 0.80, h * 0.80, w * 0.50, h * 0.88)
      ..close();

    canvas.drawPath(leftWing, ivoryPaint);
    canvas.drawPath(rightWing, ivoryPaint);

    final sagePaint = Paint()
      ..color = const Color(0xFF7FA696)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round;

    final underCurve = Path()
      ..moveTo(w * 0.14, h * 0.73)
      ..quadraticBezierTo(w * 0.33, h * 0.84, w * 0.48, h * 0.92)
      ..moveTo(w * 0.86, h * 0.73)
      ..quadraticBezierTo(w * 0.67, h * 0.84, w * 0.52, h * 0.92);
    canvas.drawPath(underCurve, sagePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
