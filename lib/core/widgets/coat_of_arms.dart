import 'package:flutter/material.dart';

/// Procedural heraldic shield crest drawn purely with vector paths.
/// Zero external assets required; seeded deterministically per kingdom.
class CoatOfArms extends StatelessWidget {
  const CoatOfArms({
    super.key,
    required this.primaryColor,
    required this.seed,
    this.size = 36,
  });

  final Color primaryColor;
  final int seed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size * 1.12),
      painter: _CoatOfArmsPainter(primaryColor: primaryColor, seed: seed),
    );
  }
}

class _CoatOfArmsPainter extends CustomPainter {
  _CoatOfArmsPainter({required this.primaryColor, required this.seed});

  final Color primaryColor;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final shield = Path()
      ..moveTo(w * 0.5, 0)
      ..lineTo(w * 0.96, h * 0.14)
      ..lineTo(w * 0.9, h * 0.58)
      ..quadraticBezierTo(w * 0.8, h * 0.84, w * 0.5, h)
      ..quadraticBezierTo(w * 0.2, h * 0.84, w * 0.1, h * 0.58)
      ..lineTo(w * 0.04, h * 0.14)
      ..close();

    canvas.drawPath(shield, Paint()..color = primaryColor);

    canvas.save();
    canvas.clipPath(shield);
    final accentPaint = Paint()..color = const Color(0xFFF0CB7B);
    final style = seed.abs() % 4;
    if (style == 0) {
      // Chevron
      final chevron = Path()
        ..moveTo(0, h * 0.65)
        ..lineTo(w * 0.5, h * 0.36)
        ..lineTo(w, h * 0.65)
        ..lineTo(w, h * 0.78)
        ..lineTo(w * 0.5, h * 0.49)
        ..lineTo(0, h * 0.78)
        ..close();
      canvas.drawPath(chevron, accentPaint);
    } else if (style == 1) {
      // Cross
      canvas.drawRect(Rect.fromLTWH(w * 0.42, 0, w * 0.16, h), accentPaint);
      canvas.drawRect(Rect.fromLTWH(0, h * 0.38, w, h * 0.14), accentPaint);
    } else if (style == 2) {
      // Quartered
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w * 0.5, h * 0.5),
        Paint()..color = Colors.black.withValues(alpha: 0.28),
      );
      canvas.drawRect(
        Rect.fromLTWH(w * 0.5, h * 0.5, w * 0.5, h * 0.5),
        Paint()..color = Colors.black.withValues(alpha: 0.28),
      );
    } else {
      // Diagonal bend
      final bend = Path()
        ..moveTo(0, h * 0.18)
        ..lineTo(w * 0.22, 0)
        ..lineTo(w, h * 0.78)
        ..lineTo(w * 0.78, h)
        ..close();
      canvas.drawPath(bend, accentPaint);
    }
    canvas.restore();

    canvas.drawPath(
      shield,
      Paint()
        ..color = const Color(0xFFD6A44B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _CoatOfArmsPainter oldDelegate) =>
      oldDelegate.primaryColor != primaryColor || oldDelegate.seed != seed;
}
