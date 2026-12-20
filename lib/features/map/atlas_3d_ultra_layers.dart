import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/models/game_state.dart';
import '../../domain/models/kingdom.dart';
import '../../domain/models/province.dart';
import 'atlas_3d_lod_painter.dart';

/// Ultra-high-level v19 cartographic & living-world layers rendered on top of
/// [Atlas3DLodPainter] in strict depth-sorted order.
class Atlas3DUltraLayers {
  const Atlas3DUltraLayers._();

  /// 1. EU4/CK3-style thick outer realm borders separating rival kingdoms.
  static void paintOuterRealmBorders(
    Canvas canvas,
    GameState state,
    Map<String, Kingdom> kingdomById,
    AtlasLodTier lod,
  ) {
    final borderGlow = lod == AtlasLodTier.farKingdom ? 5.5 : 4.2;
    for (final p in state.provinces) {
      if (p.polygon.length < 3) continue;
      final owner = kingdomById[p.ownerId];
      if (owner == null) continue;
      final realmColor = Color(owner.colorValue);
      final path = Path()..moveTo(p.polygon.first.dx, p.polygon.first.dy);
      for (var i = 1; i < p.polygon.length; i++) {
        path.lineTo(p.polygon[i].dx, p.polygon[i].dy);
      }
      path.close();

      // Subtle inner realm tint stroke
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = borderGlow
          ..strokeJoin = StrokeJoin.round
          ..color = realmColor.withValues(alpha: 0.45),
      );
    }
  }

  /// 2. Curving rivers meandering through valleys with stone arch bridges.
  static void paintWindingRiversAndBridges(
    Canvas canvas,
    GameState state,
    AtlasLodTier lod,
  ) {
    if (lod == AtlasLodTier.farKingdom) return;
    final byId = <int, Province>{for (final p in state.provinces) p.id: p};

    final bankPaint = Paint()
      ..color = const Color(0x66405938)
      ..strokeWidth = 7.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final riverPaint = Paint()
      ..color = const Color(0xCC2C88A8)
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final glintPaint = Paint()
      ..color = const Color(0x66CBEFF9)
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (final p in state.provinces) {
      if (p.biome != Biome.highland && p.biome != Biome.plains) continue;
      if (p.id % 3 != 0 || p.neighborIds.isEmpty) continue;
      final target = byId[p.neighborIds.first];
      if (target == null) continue;

      final ctrl = Offset.lerp(p.center, target.center, 0.5)! +
          Offset(18.0, -22.0);
      final path = Path()
        ..moveTo(p.center.dx - 16, p.center.dy - 14)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, target.center.dx + 14, target.center.dy + 12);
      canvas.drawPath(path, bankPaint);
      canvas.drawPath(path, riverPaint);
      canvas.drawPath(path, glintPaint);

      // Tiny stone arch bridge near river midpoint
      if (lod == AtlasLodTier.closeTactical3D) {
        final bridge = Offset.lerp(p.center, target.center, 0.5)! + const Offset(4, -6);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: bridge, width: 12, height: 6),
            const Radius.circular(2),
          ),
          Paint()..color = const Color(0xFFD6CBB4),
        );
        canvas.drawRect(
          Rect.fromCenter(center: bridge, width: 12, height: 2),
          Paint()..color = const Color(0xFF7D7262),
        );
      }
    }
  }

  /// 3. Coastal stone lighthouses with rotating golden light beams.
  static void paintCoastalLighthouses(
    Canvas canvas,
    GameState state,
    double timeSeconds,
    AtlasLodTier lod,
  ) {
    if (lod != AtlasLodTier.closeTactical3D) return;
    for (final p in state.provinces) {
      if (p.biome != Biome.coast) continue;
      final base = p.center + const Offset(-26, -12);
      final angle = timeSeconds * 1.4 + p.id;

      // Rotating volumetric light cone
      final beam = Path()
        ..moveTo(base.dx, base.dy - 14)
        ..lineTo(
          base.dx + cos(angle - 0.18) * 52,
          base.dy - 14 + sin(angle - 0.18) * 52,
        )
        ..lineTo(
          base.dx + cos(angle + 0.18) * 52,
          base.dy - 14 + sin(angle + 0.18) * 52,
        )
        ..close();
      canvas.drawPath(beam, Paint()..color = const Color(0x33FFE082));

      // Tower
      canvas.drawRect(
        Rect.fromLTWH(base.dx - 3, base.dy - 14, 6, 14),
        Paint()..color = const Color(0xFFEBE4D6),
      );
      canvas.drawRect(
        Rect.fromLTWH(base.dx - 3, base.dy - 9, 6, 4),
        Paint()..color = const Color(0xFFB54132),
      );
      canvas.drawCircle(
        Offset(base.dx, base.dy - 15),
        3.0,
        Paint()..color = const Color(0xFFFFEA8A),
      );
    }
  }

  /// 4. Animated marching legions & clash sparks on active war fronts.
  static void paintLiveMarchingArmies(
    Canvas canvas,
    GameState state,
    Map<String, Kingdom> kingdomById,
    double timeSeconds,
  ) {
    if (state.wars.isEmpty) return;
    final byId = <int, Province>{for (final p in state.provinces) p.id: p};
    final capByKingdom = <String, Province>{};
    for (final p in state.provinces) {
      if (p.isCapital || !capByKingdom.containsKey(p.ownerId)) {
        capByKingdom[p.ownerId] = p;
      }
    }

    for (final w in state.wars) {
      final origin = capByKingdom[w.attackerId];
      final target = byId[w.targetProvinceId];
      if (origin == null || target == null) continue;

      final attColor = Color(kingdomById[w.attackerId]?.colorValue ?? 0xFFC94B3F);
      // Dashed war vector arrow
      canvas.drawLine(
        origin.center,
        target.center,
        Paint()
          ..color = const Color(0x88E05A47)
          ..strokeWidth = 2.4
          ..style = PaintingStyle.stroke,
      );

      // Animated marching banner shield token
      final t = (timeSeconds * 0.35 + (w.id.hashCode % 100) / 100.0) % 1.0;
      final armyPos = Offset.lerp(origin.center, target.center, t)!;
      canvas.drawOval(
        Rect.fromCenter(center: armyPos + const Offset(2, 8), width: 16, height: 6),
        Paint()..color = const Color(0x66000000),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: armyPos, width: 14, height: 14),
          const Radius.circular(4),
        ),
        Paint()..color = attColor,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: armyPos, width: 14, height: 14),
          const Radius.circular(4),
        ),
        Paint()
          ..color = const Color(0xFFFFD86B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );

      // Clash pulse spark at target province
      final pulse = 8.0 + sin(timeSeconds * 6.0) * 4.5;
      canvas.drawCircle(
        target.center,
        pulse,
        Paint()
          ..color = const Color(0x88FF9E44)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }
  }

  /// 5. Flickering unrest flames over provinces near rebellion (55%+).
  static void paintUnrestFlames(
    Canvas canvas,
    GameState state,
    double timeSeconds,
    AtlasLodTier lod,
  ) {
    if (lod == AtlasLodTier.farKingdom) return;
    for (final p in state.provinces) {
      if (p.unrest < 55) continue;
      final flicker = sin(timeSeconds * 7.5 + p.id) * 2.5;
      final base = p.center + const Offset(16, -18);
      final flame = Path()
        ..moveTo(base.dx, base.dy - 10 - flicker)
        ..quadraticBezierTo(base.dx + 6, base.dy - 2, base.dx, base.dy + 2)
        ..quadraticBezierTo(base.dx - 6, base.dy - 2, base.dx, base.dy - 10 - flicker)
        ..close();
      canvas.drawPath(flame, Paint()..color = const Color(0xDDE05A2B));
      canvas.drawCircle(
        base + const Offset(0, -2),
        2.5,
        Paint()..color = const Color(0xFFFFE066),
      );
    }
  }

  /// 6. Clean engraved kingdom & province labels scaled cleanly by Zoom-LOD.
  static void paintEngravedLabels(
    Canvas canvas,
    GameState state,
    AtlasLodTier lod,
  ) {
    if (lod == AtlasLodTier.closeTactical3D) {
      for (final p in state.provinces) {
        _drawLabel(
          canvas,
          p.name,
          p.center + const Offset(0, 22),
          fontSize: p.isCapital ? 13 : 11,
          color: p.isCapital ? const Color(0xFFFFE699) : const Color(0xFFF0E6D2),
          bold: p.isCapital,
        );
      }
      return;
    }

    // Far / Mid LOD: draw Kingdom names at centroid of owned provinces
    for (final k in state.kingdoms) {
      final owned = state.provincesOwnedBy(k.id);
      if (owned.isEmpty) continue;
      var sx = 0.0;
      var sy = 0.0;
      for (final p in owned) {
        sx += p.center.dx;
        sy += p.center.dy;
      }
      final centroid = Offset(sx / owned.length, sy / owned.length);
      _drawLabel(
        canvas,
        k.name.toUpperCase(),
        centroid,
        fontSize: lod == AtlasLodTier.farKingdom ? 20 : 15,
        color: const Color(0xFFF5E8C8),
        bold: true,
        letterSpacing: 1.6,
      );
    }
  }

  static void _drawLabel(
    Canvas canvas,
    String text,
    Offset center, {
    required double fontSize,
    required Color color,
    bool bold = false,
    double letterSpacing = 0.4,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          letterSpacing: letterSpacing,
          color: color,
          shadows: const [
            Shadow(color: Color(0xDD000000), blurRadius: 4, offset: Offset(0, 1.5)),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
    );
  }

  /// 7. Seasonal color grading + warm tabletop vignette frame.
  static void paintAtmosphericGradeAndVignette(
    Canvas canvas,
    Size size,
    String season,
  ) {
    final rect = Offset.zero & size;
    final tint = switch (season) {
      'Winter' => const Color(0x14A3D5FF),
      'Autumn' => const Color(0x14E89B3C),
      'Summer' => const Color(0x10FFE082),
      _ => const Color(0x0A9AE09E),
    };
    canvas.drawRect(rect, Paint()..color = tint);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          radius: 0.85,
          colors: [
            Color(0x00000000),
            Color(0x55000000),
          ],
        ).createShader(rect),
    );
  }
}
