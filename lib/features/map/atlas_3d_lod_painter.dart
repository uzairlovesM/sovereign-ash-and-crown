import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../domain/models/game_state.dart';
import '../../domain/models/kingdom.dart';
import '../../domain/models/province.dart';
import '../../domain/models/treaty.dart';

/// User-selectable graphics profile for low-end to flagship Android phones.
enum AtlasQualityMode { high3D, balanced, batterySaver }

/// Automatic zoom Level-of-Detail tier keeping 60/120fps on large maps.
enum AtlasLodTier { farKingdom, midProvince, closeTactical3D }

AtlasLodTier resolveAtlasLod(double zoom, AtlasQualityMode mode) {
  if (mode == AtlasQualityMode.batterySaver) {
    return zoom < 1.1 ? AtlasLodTier.farKingdom : AtlasLodTier.midProvince;
  }
  if (zoom < 0.72) return AtlasLodTier.farKingdom;
  if (zoom < 1.35) return AtlasLodTier.midProvince;
  return AtlasLodTier.closeTactical3D;
}

/// Optional static terrain layer cache baked once via [ui.PictureRecorder].
class AtlasStaticTerrainCache {
  ui.Image? _bakedImage;
  int? _bakedSeed;
  int? _bakedOwnerHash;

  ui.Image? get image => _bakedImage;

  bool isValidFor(GameState state) {
    if (_bakedImage == null || _bakedSeed != state.seed) return false;
    return _bakedOwnerHash == _ownerSignature(state);
  }

  static int _ownerSignature(GameState state) {
    var h = 17;
    for (final p in state.provinces) {
      h = 31 * h + p.id ^ p.ownerId.hashCode ^ p.fortLevel;
    }
    return h;
  }

  Future<void> bake(GameState state, Size canvasSize) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final painter = Atlas3DLodPainter(
      state: state,
      zoom: 1.0,
      timeSeconds: 0,
      quality: AtlasQualityMode.balanced,
      terrainOnlyPass: true,
    );
    painter.paint(canvas, canvasSize);
    final picture = recorder.endRecording();
    final img = await picture.toImage(
      canvasSize.width.round().clamp(1, 4096),
      canvasSize.height.round().clamp(1, 4096),
    );
    _bakedImage?.dispose();
    _bakedImage = img;
    _bakedSeed = state.seed;
    _bakedOwnerHash = _ownerSignature(state);
  }

  void dispose() {
    _bakedImage?.dispose();
    _bakedImage = null;
  }
}

/// 3-Tier Zoom-LOD 2.5D grand-strategy map painter featuring extruded bevels,
/// directional mountain shadows, animated trade caravans, 2.5D scaled castles,
/// active siege smoke plumes, and seasonal atmospheric particles.
class Atlas3DLodPainter extends CustomPainter {
  const Atlas3DLodPainter({
    required this.state,
    required this.zoom,
    required this.timeSeconds,
    this.quality = AtlasQualityMode.high3D,
    this.selectedProvinceId,
    this.cachedTerrain,
    this.terrainOnlyPass = false,
  });

  final GameState state;
  final double zoom;
  final double timeSeconds;
  final AtlasQualityMode quality;
  final int? selectedProvinceId;
  final ui.Image? cachedTerrain;
  final bool terrainOnlyPass;

  @override
  void paint(Canvas canvas, Size size) {
    final lod = resolveAtlasLod(zoom, quality);
    final kingdomById = <String, Kingdom>{
      for (final k in state.kingdoms) k.id: k,
    };
    final warProvIds = state.wars.map((w) => w.targetProvinceId).toSet();

    // 1. Ocean backdrop + subtle shimmer waves
    if (!terrainOnlyPass && cachedTerrain == null) {
      _paintOcean(canvas, size);
    } else if (terrainOnlyPass) {
      _paintOcean(canvas, size);
    }

    // 2. Static terrain (either baked image or live extruded 2.5D polygons)
    if (cachedTerrain != null && !terrainOnlyPass) {
      canvas.drawImage(cachedTerrain!, Offset.zero, Paint());
    } else {
      _paintProvinces25D(canvas, kingdomById, lod);
    }

    if (terrainOnlyPass) return;

    // 3. Selection highlight ring
    if (selectedProvinceId != null) {
      for (final p in state.provinces) {
        if (p.id == selectedProvinceId) {
          final path = _polygonPath(p.polygon);
          canvas.drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3.2
              ..color = const Color(0xFFFFD86B),
          );
          break;
        }
      }
    }

    // 4. Mid & Close LOD: Animated dashed trade routes & moving caravans
    if (lod != AtlasLodTier.farKingdom) {
      _paintTradeCaravans(canvas, kingdomById);
    }

    // 5. Close LOD: Extruded 2.5D castles, fort walls, capital crowns, banners
    if (lod == AtlasLodTier.closeTactical3D) {
      _paintCastles25D(canvas, kingdomById, warProvIds);
    } else if (lod == AtlasLodTier.midProvince) {
      _paintFortDots(canvas, kingdomById, warProvIds);
    }

    // 6. Active siege smoke & embers
    for (final p in state.provinces) {
      if (warProvIds.contains(p.id)) {
        _paintSiegeSmoke(canvas, p.center);
      }
    }

    // 7. Seasonal atmosphere particles
    if (quality != AtlasQualityMode.batterySaver) {
      _paintSeasonalParticles(canvas, size);
    }
  }

  void _paintOcean(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final oceanPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF0E1B26),
          Color(0xFF142838),
          Color(0xFF0A141D),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, oceanPaint);

    // Subtle longitude/latitude rhumb lines
    final gridPaint = Paint()
      ..color = const Color(0x18D4AF37)
      ..strokeWidth = 1.0;
    const step = 180.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  void _paintProvinces25D(
    Canvas canvas,
    Map<String, Kingdom> kingdomById,
    AtlasLodTier lod,
  ) {
    final drawDepth = quality == AtlasQualityMode.high3D;

    // Extrusion shadow pass first for pseudo-3D continent lift
    if (drawDepth) {
      final shadowPaint = Paint()..color = const Color(0x55000000);
      for (final p in state.provinces) {
        if (p.polygon.length < 3) continue;
        canvas.save();
        canvas.translate(5, 8);
        canvas.drawPath(_polygonPath(p.polygon), shadowPaint);
        canvas.restore();
      }
    }

    for (final p in state.provinces) {
      if (p.polygon.length < 3) continue;
      final path = _polygonPath(p.polygon);
      final owner = kingdomById[p.ownerId];
      final baseColor = owner != null
          ? Color(owner.colorValue)
          : const Color(0xFF5A5144);

      final biomeTint = switch (p.biome) {
        Biome.highland => const Color(0xFF8C867B),
        Biome.forest => const Color(0xFF3E6340),
        Biome.desert => const Color(0xFFB59457),
        Biome.coast => const Color(0xFF6B8E9B),
        Biome.plains => const Color(0xFF8A9A5B),
      };

      final fill = Color.lerp(baseColor, biomeTint, 0.28) ?? baseColor;
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.fill
          ..color = fill.withValues(alpha: 0.92),
      );

      // Border stroke (softer far away, crisp dark engraved ink close up)
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = lod == AtlasLodTier.farKingdom ? 0.8 : 1.4
          ..color = const Color(0xAA16120D),
      );

      // Highland ridge hachures for 3D terrain readability
      if (p.biome == Biome.highland && lod != AtlasLodTier.farKingdom) {
        final ridge = Paint()
          ..color = const Color(0x66221B14)
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round;
        final c = p.center;
        canvas.drawLine(c + const Offset(-10, 4), c + const Offset(-3, -6), ridge);
        canvas.drawLine(c + const Offset(-3, -6), c + const Offset(4, 4), ridge);
        canvas.drawLine(c + const Offset(2, 6), c + const Offset(9, -4), ridge);
        canvas.drawLine(c + const Offset(9, -4), c + const Offset(15, 6), ridge);
      }
    }
  }

  void _paintTradeCaravans(
    Canvas canvas,
    Map<String, Kingdom> kingdomById,
  ) {
    final tradePairs = state.treaties
        .where((t) => t.clauses.contains(TreatyClause.tradeAgreement))
        .toList();
    if (tradePairs.isEmpty) return;

    final capByKingdom = <String, Province>{};
    for (final p in state.provinces) {
      if (p.isCapital || !capByKingdom.containsKey(p.ownerId)) {
        capByKingdom[p.ownerId] = p;
      }
    }

    final linePaint = Paint()
      ..color = const Color(0x99F0C860)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;

    for (final t in tradePairs) {
      final a = capByKingdom[t.kingdomA];
      final b = capByKingdom[t.kingdomB];
      if (a == null || b == null) continue;
      canvas.drawLine(a.center, b.center, linePaint);

      // Moving golden caravan dot along the route
      final prog = (timeSeconds * 0.22 + (t.id.hashCode % 100) / 100.0) % 1.0;
      final pos = Offset.lerp(a.center, b.center, prog)!;
      canvas.drawCircle(pos, 4.0, Paint()..color = const Color(0xFFFFD86B));
      canvas.drawCircle(
        pos,
        6.5,
        Paint()
          ..color = const Color(0x44FFD86B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
  }

  void _paintFortDots(
    Canvas canvas,
    Map<String, Kingdom> kingdomById,
    Set<int> warProvIds,
  ) {
    for (final p in state.provinces) {
      final c = p.center;
      final isWar = warProvIds.contains(p.id);
      canvas.drawCircle(
        c,
        p.isCapital ? 5.8 : 3.6,
        Paint()
          ..color = isWar
              ? const Color(0xFFE05A47)
              : (p.isCapital
                  ? const Color(0xFFD4AF37)
                  : const Color(0xCCEDE2CC)),
      );
    }
  }

  void _paintCastles25D(
    Canvas canvas,
    Map<String, Kingdom> kingdomById,
    Set<int> warProvIds,
  ) {
    for (final p in state.provinces) {
      final c = p.center;
      final h = 10.0 + p.fortLevel * 5.0 + (p.isCapital ? 8.0 : 0.0);
      final w = 14.0 + p.fortLevel * 2.5;
      final owner = kingdomById[p.ownerId];
      final flagColor = owner != null
          ? Color(owner.colorValue)
          : const Color(0xFFD4AF37);

      // Ground shadow
      canvas.drawOval(
        Rect.fromCenter(
          center: c + const Offset(3, 5),
          width: w + 8,
          height: 8,
        ),
        Paint()..color = const Color(0x66000000),
      );

      // Left sunlit wall
      canvas.drawRect(
        Rect.fromLTWH(c.dx - w / 2, c.dy - h, w * 0.55, h),
        Paint()..color = const Color(0xFFD6CEBE),
      );

      // Right shaded wall (pseudo-3D lighting)
      canvas.drawRect(
        Rect.fromLTWH(c.dx - w / 2 + w * 0.55, c.dy - h, w * 0.45, h),
        Paint()..color = const Color(0xFF9E9482),
      );

      // Battlements / crenels
      for (var i = 0; i < 3; i++) {
        canvas.drawRect(
          Rect.fromLTWH(c.dx - w / 2 + i * (w / 2.6), c.dy - h - 4, 4, 4),
          Paint()..color = const Color(0xFFE6DEC9),
        );
      }

      // Flagpole + waving kingdom banner
      final poleTop = Offset(c.dx, c.dy - h - 14);
      canvas.drawLine(
        Offset(c.dx, c.dy - h - 2),
        poleTop,
        Paint()
          ..color = const Color(0xFF2B231A)
          ..strokeWidth = 1.6,
      );
      final wave = sin(timeSeconds * 3.5 + p.id) * 2.5;
      final flag = Path()
        ..moveTo(poleTop.dx, poleTop.dy)
        ..lineTo(poleTop.dx + 11, poleTop.dy + 3 + wave)
        ..lineTo(poleTop.dx, poleTop.dy + 7)
        ..close();
      canvas.drawPath(flag, Paint()..color = flagColor);

      if (p.isCapital) {
        canvas.drawCircle(
          poleTop + const Offset(0, -3),
          3.2,
          Paint()..color = const Color(0xFFFFD86B),
        );
      }
      if (warProvIds.contains(p.id)) {
        canvas.drawCircle(
          c,
          w,
          Paint()
            ..color = const Color(0x55E05A47)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }
    }
  }

  void _paintSiegeSmoke(Canvas canvas, Offset origin) {
    for (var i = 0; i < 4; i++) {
      final t = (timeSeconds * 0.65 + i * 0.25) % 1.0;
      final drift = Offset(sin(t * 6 + i) * 7.0, -t * 28.0);
      final radius = 4.0 + t * 8.0;
      canvas.drawCircle(
        origin + drift,
        radius,
        Paint()
          ..color = Color.lerp(
            const Color(0x99E05A47),
            const Color(0x22333333),
            t,
          )!,
      );
    }
  }

  void _paintSeasonalParticles(Canvas canvas, Size size) {
    final season = state.season;
    final particleColor = switch (season) {
      'Winter' => const Color(0xAAFFFFFF),
      'Autumn' => const Color(0x99D9843B),
      'Summer' => const Color(0x55FFD86B),
      _ => const Color(0x66C7E8A9),
    };
    final paint = Paint()..color = particleColor;
    final count = quality == AtlasQualityMode.high3D ? 36 : 18;
    for (var i = 0; i < count; i++) {
      final seedX = (i * 97.3) % size.width;
      final seedY = (i * 61.7 + timeSeconds * (season == 'Winter' ? 42 : 20)) %
          size.height;
      final sway = sin(timeSeconds * 1.4 + i) * 14.0;
      canvas.drawCircle(
        Offset((seedX + sway).clamp(0, size.width), seedY),
        season == 'Winter' ? 2.4 : 1.9,
        paint,
      );
    }
  }

  Path _polygonPath(List<Offset> poly) {
    final path = Path()..moveTo(poly.first.dx, poly.first.dy);
    for (var i = 1; i < poly.length; i++) {
      path.lineTo(poly[i].dx, poly[i].dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant Atlas3DLodPainter oldDelegate) {
    return oldDelegate.zoom != zoom ||
        oldDelegate.timeSeconds != timeSeconds ||
        oldDelegate.quality != quality ||
        oldDelegate.selectedProvinceId != selectedProvinceId ||
        oldDelegate.state.turn != state.turn;
  }
}

/// Optional subtle 3D tabletop perspective wrapper giving flat maps depth.
class Atlas3DViewport extends StatelessWidget {
  const Atlas3DViewport({
    super.key,
    required this.child,
    this.tiltEnabled = true,
  });

  final Widget child;
  final bool tiltEnabled;

  @override
  Widget build(BuildContext context) {
    if (!tiltEnabled) return child;
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.00055)
      ..rotateX(-0.18);
    return Transform(
      alignment: Alignment.center,
      transform: matrix,
      child: child,
    );
  }
}
