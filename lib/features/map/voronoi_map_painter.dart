import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../domain/engine/v2_systems.dart';
import '../../domain/models/game_state.dart';
import '../../domain/models/kingdom.dart';
import '../../domain/models/province.dart';

/// Realistic 16th-century engraved cartographic atlas painter.
/// Features coastal ripple bands, rhumb windrose lines, mountain hachures,
/// forest clusters, 4 map modes, animated trade caravans, siege rings,
/// rotating compass bezel, and live seasonal weather particles.
class VoronoiMapPainter extends CustomPainter {
  VoronoiMapPainter({
    required this.state,
    required this.isDark,
    required this.mapMode,
    required this.pulse,
  });

  final GameState state;
  final bool isDark;
  final MapMode mapMode;
  final double pulse; // 0..1 continuous loop

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // 1. Ocean bathymetry gradient
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 0.92,
          colors: isDark
              ? const [Color(0xFF233952), Color(0xFF0E1622)]
              : const [Color(0xFFA7C1D4), Color(0xFF5D7A91)],
        ).createShader(rect),
    );

    // 2. Windrose rhumb lines radiating from compass center
    const compassCenter = Offset(108, 650);
    final rhumbPaint = Paint()
      ..color = (isDark ? SovereignColors.goldLight : SovereignColors.ink)
          .withValues(alpha: 0.08)
      ..strokeWidth = 0.8;
    for (var i = 0; i < 16; i++) {
      final angle = i * (pi / 8);
      canvas.drawLine(
        compassCenter,
        compassCenter + Offset(cos(angle) * 1400, sin(angle) * 1400),
        rhumbPaint,
      );
    }

    // Build province paths once
    final paths = <int, Path>{};
    for (final prov in state.provinces) {
      if (prov.polygon.length < 3) continue;
      final path = Path()..moveTo(prov.polygon.first.dx, prov.polygon.first.dy);
      for (var i = 1; i < prov.polygon.length; i++) {
        path.lineTo(prov.polygon[i].dx, prov.polygon[i].dy);
      }
      path.close();
      paths[prov.id] = path;
    }

    // 3. Engraved coastal ripple bands extending into the sea
    for (final entry in paths.entries) {
      canvas.drawPath(
        entry.value,
        Paint()
          ..color = (isDark ? const Color(0xFF7FA6C7) : const Color(0xFF314D63))
              .withValues(alpha: 0.14)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 22
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        entry.value,
        Paint()
          ..color = (isDark ? const Color(0xFFA3C5DE) : const Color(0xFFEDE4CE))
              .withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final kingdomById = {for (final k in state.kingdoms) k.id: k};
    final warProvinces = {for (final w in state.wars) w.targetProvinceId};

    // 4. Province fills, relief shading, and borders
    for (final prov in state.provinces) {
      final path = paths[prov.id];
      if (path == null) continue;
      final owner = kingdomById[prov.ownerId];
      final isSelected = prov.id == state.selectedProvinceId;
      final isWarTarget = warProvinces.contains(prov.id);

      canvas.drawPath(
        path.shift(const Offset(0, 4)),
        Paint()..color = Colors.black.withValues(alpha: 0.28),
      );

      var fillColor = _resolveProvinceColor(prov, owner);
      if (isSelected) {
        fillColor = Color.lerp(fillColor, SovereignColors.goldLight, 0.30)!;
      }
      canvas.drawPath(path, Paint()..color = fillColor);

      canvas.save();
      canvas.clipPath(path);
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: isDark ? 0.08 : 0.16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
      _drawBiomeGlyphs(canvas, prov);
      canvas.restore();

      canvas.drawPath(
        path,
        Paint()
          ..color = isWarTarget
              ? SovereignColors.crimson
              : (isSelected
                  ? SovereignColors.goldLight
                  : SovereignColors.obsidian.withValues(alpha: 0.78))
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 3.2 : (isWarTarget ? 2.8 : 1.4),
      );
    }

    // 5. Animated golden trade caravans along treaty routes
    for (final t in state.treaties) {
      final capA = state.provinces.firstWhere(
        (p) => p.ownerId == t.kingdomA,
        orElse: () => state.provinces.first,
      );
      final capB = state.provinces.firstWhere(
        (p) => p.ownerId == t.kingdomB,
        orElse: () => state.provinces.first,
      );
      canvas.drawLine(
        capA.center,
        capB.center,
        Paint()
          ..color = SovereignColors.goldLight.withValues(alpha: 0.45)
          ..strokeWidth = 1.8,
      );
      final caravanPos = Offset.lerp(capA.center, capB.center, pulse)!;
      canvas.drawCircle(
        caravanPos,
        4.2,
        Paint()..color = SovereignColors.goldLight,
      );
      canvas.drawCircle(
        caravanPos,
        7.5,
        Paint()..color = SovereignColors.gold.withValues(alpha: 0.25),
      );
    }

    // 6. Pulsing crimson siege rings on war targets
    for (final provId in warProvinces) {
      final prov = state.provinces.firstWhere(
        (p) => p.id == provId,
        orElse: () => state.provinces.first,
      );
      final ringRadius = 18 + pulse * 18;
      canvas.drawCircle(
        prov.center,
        ringRadius,
        Paint()
          ..color = SovereignColors.crimson.withValues(alpha: (1 - pulse) * 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }

    // 7. Capitals, forts, and crisp cartographic labels
    for (final prov in state.provinces) {
      if (prov.isCapital) {
        canvas.drawCircle(
          prov.center - const Offset(0, 14),
          5.5,
          Paint()..color = SovereignColors.goldLight,
        );
        canvas.drawCircle(
          prov.center - const Offset(0, 14),
          5.5,
          Paint()
            ..color = SovereignColors.obsidian
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      } else if (prov.fortLevel >= 2) {
        final fortRect = Rect.fromCenter(
          center: prov.center - const Offset(0, 14),
          width: 7,
          height: 7,
        );
        canvas.drawRect(fortRect, Paint()..color = const Color(0xFFEAE2CF));
      }

      final tp = TextPainter(
        text: TextSpan(
          text: prov.name,
          style: TextStyle(
            color: Colors.white.withValues(
              alpha: prov.id == state.selectedProvinceId ? 1.0 : 0.90,
            ),
            fontSize: prov.isCapital ? 11.8 : 9.8,
            fontWeight: prov.isCapital ? FontWeight.w800 : FontWeight.w600,
            letterSpacing: prov.isCapital ? 0.5 : 0.1,
            shadows: const [
              Shadow(color: Colors.black, blurRadius: 5),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(prov.center.dx - tp.width / 2, prov.center.dy - 4));

      if (prov.unrest >= 60) {
        canvas.drawCircle(
          prov.center + const Offset(0, 16),
          4.2,
          Paint()..color = SovereignColors.crimson,
        );
      }
    }

    // 8. Live seasonal weather particles across the living map
    _drawSeasonalParticles(canvas, size);

    // 9. Ornate antique compass rose with rotating bezel & double border frame
    _drawCompassRose(canvas, compassCenter, 44);
    _drawAtlasBorder(canvas, size);
  }

  void _drawSeasonalParticles(Canvas canvas, Size size) {
    final season = state.season;
    final Color color = switch (season) {
      'Winter' => Colors.white.withValues(alpha: 0.45),
      'Autumn' => const Color(0xFFD98B3E).withValues(alpha: 0.38),
      'Spring' => const Color(0xFF9FE3B0).withValues(alpha: 0.30),
      _ => SovereignColors.goldLight.withValues(alpha: 0.28),
    };
    final paint = Paint()..color = color;
    final rng = Random(77);
    for (var i = 0; i < 28; i++) {
      final bx = rng.nextDouble() * size.width;
      final by = rng.nextDouble() * size.height;
      final dx = (bx + pulse * (season == 'Autumn' ? 95 : 42)) % size.width;
      final dy = (by + pulse * (season == 'Winter' ? 110 : 60)) % size.height;
      final radius = season == 'Winter' ? 2.1 : 1.7;
      canvas.drawCircle(Offset(dx, dy), radius, paint);
    }
  }

  Color _resolveProvinceColor(Province prov, Kingdom? owner) {
    switch (mapMode) {
      case MapMode.political:
        final base = owner != null ? Color(owner.colorValue) : Colors.grey;
        return base.withValues(alpha: isDark ? 0.86 : 0.80);
      case MapMode.unrest:
        final t = (prov.unrest / 100).clamp(0.0, 1.0);
        return Color.lerp(
          const Color(0xFF3F7D58),
          const Color(0xFFC94A4A),
          t,
        )!;
      case MapMode.wealth:
        final t = ((prov.goldYield - 12) / 36).clamp(0.0, 1.0);
        return Color.lerp(
          const Color(0xFF474E59),
          const Color(0xFFE0B14C),
          t,
        )!;
      case MapMode.biomes:
        return switch (prov.biome) {
          Biome.plains => const Color(0xFF7D9A5E),
          Biome.forest => const Color(0xFF3D6644),
          Biome.highland => const Color(0xFF756E66),
          Biome.coast => const Color(0xFF6B918E),
          Biome.desert => const Color(0xFFC4A265),
        };
    }
  }

  void _drawBiomeGlyphs(Canvas canvas, Province prov) {
    final stroke = Paint()
      ..color = Colors.black.withValues(alpha: 0.25)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    if (prov.biome == Biome.highland) {
      for (final dx in const [-26.0, 22.0]) {
        final peak = prov.center + Offset(dx, -22);
        final mountain = Path()
          ..moveTo(peak.dx - 11, peak.dy + 9)
          ..lineTo(peak.dx, peak.dy - 7)
          ..lineTo(peak.dx + 11, peak.dy + 9);
        canvas.drawPath(mountain, stroke);
        canvas.drawLine(peak + const Offset(0, -7), peak + const Offset(4, 9), stroke);
        canvas.drawLine(peak + const Offset(3, -1), peak + const Offset(7, 9), stroke);
      }
    } else if (prov.biome == Biome.forest) {
      final treePaint = Paint()..color = Colors.black.withValues(alpha: 0.2);
      for (final off in const [Offset(-28, -18), Offset(-18, -22), Offset(24, -18)]) {
        final base = prov.center + off;
        final tri = Path()
          ..moveTo(base.dx, base.dy - 9)
          ..lineTo(base.dx - 5, base.dy + 2)
          ..lineTo(base.dx + 5, base.dy + 2)
          ..close();
        canvas.drawPath(tri, treePaint);
      }
    } else if (prov.biome == Biome.desert) {
      for (final off in const [Offset(-24, 18), Offset(18, -20)]) {
        final p = prov.center + off;
        final dune = Path()
          ..moveTo(p.dx - 12, p.dy)
          ..quadraticBezierTo(p.dx, p.dy - 6, p.dx + 12, p.dy);
        canvas.drawPath(dune, stroke);
      }
    }
  }

  void _drawCompassRose(Canvas canvas, Offset center, double radius) {
    final gold = Paint()
      ..color = SovereignColors.gold.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(center, radius, gold);
    canvas.drawCircle(center, radius * 0.76, gold);

    // Subtle animated outer compass bezel marker
    final bezelAngle = pulse * 2 * pi;
    final bezelPos =
        center + Offset(cos(bezelAngle) * radius, sin(bezelAngle) * radius);
    canvas.drawCircle(
      bezelPos,
      3.0,
      Paint()..color = SovereignColors.goldLight,
    );

    final fill = Paint()..color = SovereignColors.goldLight.withValues(alpha: 0.78);
    for (var i = 0; i < 8; i++) {
      final angle = i * (pi / 4);
      final len = i.isEven ? radius * 0.96 : radius * 0.62;
      final tip = center + Offset(cos(angle) * len, sin(angle) * len);
      final left = center + Offset(cos(angle - 0.26) * 8, sin(angle - 0.26) * 8);
      final right = center + Offset(cos(angle + 0.26) * 8, sin(angle + 0.26) * 8);
      final star = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(left.dx, left.dy)
        ..lineTo(right.dx, right.dy)
        ..close();
      canvas.drawPath(star, i.isEven ? fill : gold);
    }
    canvas.drawCircle(center, 4, fill);
  }

  void _drawAtlasBorder(Canvas canvas, Size size) {
    final outer = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    final inner = Rect.fromLTWH(16, 16, size.width - 32, size.height - 32);
    final borderPaint = Paint()
      ..color = SovereignColors.gold.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRect(outer, borderPaint);
    canvas.drawRect(inner, borderPaint..strokeWidth = 1.0);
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
          (p.dx <
              (xj - xi) * (p.dy - yi) / ((yj - yi) == 0 ? 0.0001 : (yj - yi)) +
                  xi);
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
      oldDelegate.isDark != isDark ||
      oldDelegate.mapMode != mapMode ||
      oldDelegate.pulse != pulse;
}

extension KingdomColorX on Kingdom {
  Color get uiColor => Color(colorValue);
}
