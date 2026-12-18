import 'package:flutter/material.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../domain/models/game_state.dart';
import '../../domain/models/kingdom.dart';
import '../../domain/models/province.dart';

/// High-FPS CustomPainter for the procedural Voronoi continent atlas.
class VoronoiMapPainter extends CustomPainter {
  VoronoiMapPainter({
    required this.state,
    required this.isDark,
  });

  final GameState state;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Ocean backdrop gradient
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 0.92,
          colors: isDark
              ? const [SovereignColors.oceanLight, SovereignColors.oceanDark]
              : const [Color(0xFF9AB4C8), Color(0xFF5D7A91)],
        ).createShader(rect),
    );

    // Subtle cartographic lat/long graticule lines
    final gridPaint = Paint()
      ..color = (isDark ? Colors.white : SovereignColors.ink).withValues(alpha: 0.06)
      ..strokeWidth = 1.0;
    for (var x = 100.0; x < size.width; x += 120) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 80.0; y < size.height; y += 120) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final kingdomById = {for (final k in state.kingdoms) k.id: k};
    final warProvinces = {for (final w in state.wars) w.targetProvinceId};

    // Draw province fills and borders
    for (final prov in state.provinces) {
      if (prov.polygon.length < 3) continue;
      final owner = kingdomById[prov.ownerId];
      final baseColor = owner != null ? Color(owner.colorValue) : Colors.grey;
      final isSelected = prov.id == state.selectedProvinceId;
      final isWarTarget = warProvinces.contains(prov.id);

      final path = Path()..moveTo(prov.polygon.first.dx, prov.polygon.first.dy);
      for (var i = 1; i < prov.polygon.length; i++) {
        path.lineTo(prov.polygon[i].dx, prov.polygon[i].dy);
      }
      path.close();

      // Subtle soft drop shadow for continent depth
      canvas.drawPath(
        path.shift(const Offset(0, 4)),
        Paint()..color = Colors.black.withValues(alpha: 0.24),
      );

      final fillColor = isSelected
          ? Color.lerp(baseColor, Colors.white, 0.24)!
          : baseColor.withValues(alpha: isDark ? 0.84 : 0.78);
      canvas.drawPath(path, Paint()..color = fillColor);

      // Subtle biome tint dot texture
      canvas.drawPath(
        path,
        Paint()
          ..color = isWarTarget
              ? SovereignColors.crimson
              : (isSelected ? SovereignColors.goldLight : SovereignColors.obsidian.withValues(alpha: 0.72))
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 3.0 : (isWarTarget ? 2.6 : 1.4),
      );
    }

    // Draw subtle trade links for allied/trade treaties
    final tradePaint = Paint()
      ..color = SovereignColors.goldLight.withValues(alpha: 0.65)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    for (final t in state.treaties) {
      final capA = state.provinces.firstWhere(
        (p) => p.ownerId == t.kingdomA,
        orElse: () => state.provinces.first,
      );
      final capB = state.provinces.firstWhere(
        (p) => p.ownerId == t.kingdomB,
        orElse: () => state.provinces.first,
      );
      canvas.drawLine(capA.center, capB.center, tradePaint);
    }

    // Draw crisp province names & capital stars
    for (final prov in state.provinces) {
      if (prov.isCapital) {
        canvas.drawCircle(
          prov.center - const Offset(0, 12),
          5.0,
          Paint()..color = SovereignColors.goldLight,
        );
        canvas.drawCircle(
          prov.center - const Offset(0, 12),
          5.0,
          Paint()
            ..color = SovereignColors.obsidian
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }

      final tp = TextPainter(
        text: TextSpan(
          text: prov.name,
          style: TextStyle(
            color: Colors.white.withValues(alpha: prov.id == state.selectedProvinceId ? 1.0 : 0.88),
            fontSize: prov.isCapital ? 11.5 : 10.0,
            fontWeight: prov.isCapital ? FontWeight.w700 : FontWeight.w500,
            shadows: const [
              Shadow(color: Colors.black, blurRadius: 4),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(prov.center.dx - tp.width / 2, prov.center.dy - 4),
      );

      if (prov.unrest >= 60) {
        canvas.drawCircle(
          prov.center + const Offset(0, 16),
          4.0,
          Paint()..color = SovereignColors.crimson,
        );
      }
    }
  }

  /// Ray-casting point-in-polygon check for crisp province tap selection.
  static int? hitTestProvince(List<Province> provinces, Offset point) {
    for (final prov in provinces) {
      if (_containsPoint(prov.polygon, point)) {
        return prov.id;
      }
    }
    return null;
  }

  static bool _containsPoint(List<Offset> poly, Offset p) {
    var inside = false;
    for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
      final xi = poly[i].dx;
      final yi = poly[i].dy;
      final xj = poly[j].dx;
      final yj = poly[j].dy;
      final intersect = ((yi > p.dy) != (yj > p.dy)) &&
          (p.dx < (xj - xi) * (p.dy - yi) / ((yj - yi) == 0 ? 0.0001 : (yj - yi)) + xi);
      if (intersect) inside = !inside;
    }
    return inside;
  }

  @override
  bool shouldRepaint(covariant VoronoiMapPainter oldDelegate) =>
      oldDelegate.state.turn != state.turn ||
      oldDelegate.state.selectedProvinceId != state.selectedProvinceId ||
      oldDelegate.state.provinces != state.provinces ||
      oldDelegate.state.treaties.length != state.treaties.length ||
      oldDelegate.state.wars.length != state.wars.length ||
      oldDelegate.isDark != isDark;
}

extension KingdomColorX on Kingdom {
  Color get uiColor => Color(colorValue);
}
