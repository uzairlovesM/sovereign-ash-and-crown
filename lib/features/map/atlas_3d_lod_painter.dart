import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../domain/models/game_state.dart';
import '../../domain/models/kingdom.dart';
import '../../domain/models/province.dart';
import '../../domain/models/treaty.dart';
import 'atlas_3d_ultra_layers.dart';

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

/// v19 Living 3D/2.5D Grand Strategy World Atlas Painter.
///
/// Renders: animated ocean waves & shoreline foam, procedural islands & ships,
/// extruded continental cliff walls & shadows, EU4-style outer realm borders,
/// winding rivers & stone bridges, curved medieval cobblestone roads/streets,
/// 3D snow-capped mountains, pine/broadleaf forests, farmland rows, desert
/// dunes & oases, coastal docks & rotating lighthouses, 2.5D castles with
/// village houses, waving kingdom banners, live marching armies & clash sparks,
/// siege smoke & unrest flames, engraved realm/province labels, drifting cloud
/// shadows, compass rose, seasonal particles, and atmospheric grading.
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

    // 1. Living ocean, wave shimmer, procedural islands & sea ships
    _paintOcean(canvas, size);
    if (!terrainOnlyPass) {
      _paintIslands(canvas, size, lod);
      if (lod != AtlasLodTier.farKingdom) {
        _paintSeaShips(canvas, size);
      }
    }

    // 2. Coastal turquoise shallows + animated white shoreline foam + 3D terrain
    if (cachedTerrain == null || terrainOnlyPass) {
      _paintShorelineFoam(canvas);
      _paintProvinces25D(canvas, kingdomById, lod);
    } else {
      canvas.drawImage(cachedTerrain!, Offset.zero, Paint());
    }

    if (terrainOnlyPass) return;

    // 3. EU4/CK3 outer realm borders
    Atlas3DUltraLayers.paintOuterRealmBorders(canvas, state, kingdomById, lod);

    // 4. Winding rivers & stone arch bridges + cobblestone roads/streets
    Atlas3DUltraLayers.paintWindingRiversAndBridges(canvas, state, lod);
    if (lod != AtlasLodTier.farKingdom) {
      _paintRoadsAndStreets(canvas);
    }

    // 5. Selection highlight glow ring
    if (selectedProvinceId != null) {
      for (final p in state.provinces) {
        if (p.id == selectedProvinceId && p.polygon.length >= 3) {
          final path = _polygonPath(p.polygon);
          canvas.drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6.0
              ..color = const Color(0x55FFD86B),
          );
          canvas.drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.6
              ..color = const Color(0xFFFFE082),
          );
          break;
        }
      }
    }

    // 6. Biome 3D props & rotating coastal lighthouses
    _paintBiomeLandmarks3D(canvas, lod);
    Atlas3DUltraLayers.paintCoastalLighthouses(canvas, state, timeSeconds, lod);

    // 7. Trade routes, golden caravans & live marching armies
    if (lod != AtlasLodTier.farKingdom) {
      _paintTradeCaravans(canvas);
    }
    Atlas3DUltraLayers.paintLiveMarchingArmies(
      canvas,
      state,
      kingdomById,
      timeSeconds,
    );

    // 8. Settlements: extruded 2.5D castles + village cottages (or clean dots)
    if (lod == AtlasLodTier.closeTactical3D) {
      _paintCastlesAndVillages25D(canvas, kingdomById, warProvIds);
    } else if (lod == AtlasLodTier.midProvince) {
      _paintMidSettlements(canvas, kingdomById, warProvIds);
    }

    // 9. Active siege smoke & rebellion unrest flames
    for (final p in state.provinces) {
      if (warProvIds.contains(p.id)) {
        _paintSiegeSmoke(canvas, p.center);
      }
    }
    Atlas3DUltraLayers.paintUnrestFlames(canvas, state, timeSeconds, lod);

    // 10. Engraved realm/province labels
    Atlas3DUltraLayers.paintEngravedLabels(canvas, state, lod);

    // 11. Drifting cloud shadows, seasonal particles, grade & vignette
    if (quality == AtlasQualityMode.high3D) {
      _paintCloudShadows(canvas, size);
      Atlas3DUltraLayers.paintAtmosphericGradeAndVignette(
        canvas,
        size,
        state.season,
      );
    }
    if (quality != AtlasQualityMode.batterySaver) {
      _paintSeasonalParticles(canvas, size);
    }

    // 12. Engraved nautical compass rose
    _paintCompassRose(canvas, Offset(size.width - 135, size.height - 135));
  }

  void _paintOcean(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.0, 0.0),
          radius: 0.95,
          colors: [
            Color(0xFF1A4B63),
            Color(0xFF113144),
            Color(0xFF0A1D2B),
          ],
        ).createShader(rect),
    );

    final gridPaint = Paint()
      ..color = const Color(0x16D4AF37)
      ..strokeWidth = 1.0;
    const step = 220.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final wavePaint = Paint()
      ..color = const Color(0x28A7E2F2)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final waveCount = quality == AtlasQualityMode.batterySaver ? 24 : 52;
    for (var i = 0; i < waveCount; i++) {
      final bx = (i * 211.0) % size.width;
      final by = (i * 137.0) % size.height;
      final drift = sin(timeSeconds * 0.9 + i * 0.7) * 14.0;
      final path = Path()
        ..moveTo(bx + drift, by)
        ..quadraticBezierTo(bx + drift + 12, by - 4, bx + drift + 24, by);
      canvas.drawPath(path, wavePaint);
    }
  }

  void _paintIslands(Canvas canvas, Size size, AtlasLodTier lod) {
    final seeds = <Offset>[
      const Offset(210, 260),
      const Offset(290, 310),
      Offset(size.width - 240, 290),
      Offset(size.width - 190, 350),
      Offset(260, size.height - 270),
      Offset(330, size.height - 220),
      Offset(size.width - 290, size.height - 340),
      Offset(size.width * 0.50, 140),
      Offset(size.width * 0.48, size.height - 140),
      Offset(150, size.height * 0.52),
      Offset(size.width - 150, size.height * 0.48),
    ];

    for (var i = 0; i < seeds.length; i++) {
      final c = seeds[i];
      final rx = 28.0 + (i % 3) * 14.0;
      final ry = 18.0 + (i % 2) * 10.0;
      final foamPulse = sin(timeSeconds * 1.5 + i) * 3.0;

      canvas.drawOval(
        Rect.fromCenter(
          center: c,
          width: rx * 2.55 + foamPulse,
          height: ry * 2.55 + foamPulse,
        ),
        Paint()..color = const Color(0x3857B8C8),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: c,
          width: rx * 2.15 + foamPulse * 0.6,
          height: ry * 2.15 + foamPulse * 0.6,
        ),
        Paint()
          ..color = const Color(0x66EAF9FF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      canvas.drawOval(
        Rect.fromCenter(center: c + const Offset(3, 6), width: rx * 2, height: ry * 2),
        Paint()..color = const Color(0x66000000),
      );
      canvas.drawOval(
        Rect.fromCenter(center: c, width: rx * 2, height: ry * 2),
        Paint()..color = const Color(0xFFCBB07D),
      );
      canvas.drawOval(
        Rect.fromCenter(center: c + const Offset(-1, -2), width: rx * 1.55, height: ry * 1.5),
        Paint()..color = const Color(0xFF4C7A42),
      );

      if (lod != AtlasLodTier.farKingdom) {
        _drawTree(canvas, c + const Offset(-8, -3), 0.72);
        _drawTree(canvas, c + const Offset(7, -1), 0.64);
      }
    }
  }

  void _paintSeaShips(Canvas canvas, Size size) {
    final routes = <(Offset, Offset)>[
      (const Offset(180, 320), const Offset(520, 480)),
      (Offset(size.width - 180, 320), Offset(size.width - 520, 560)),
      (Offset(260, size.height - 260), Offset(620, size.height - 460)),
    ];
    for (var i = 0; i < routes.length; i++) {
      final (a, b) = routes[i];
      final t = (timeSeconds * 0.14 + i * 0.33) % 1.0;
      final pos = Offset.lerp(a, b, t)!;
      canvas.drawCircle(
        Offset.lerp(a, b, (t - 0.03).clamp(0.0, 1.0))!,
        3.5,
        Paint()..color = const Color(0x44FFFFFF),
      );
      canvas.drawOval(
        Rect.fromCenter(center: pos, width: 12, height: 6),
        Paint()..color = const Color(0xFF5D3A1A),
      );
      final sail = Path()
        ..moveTo(pos.dx, pos.dy - 10)
        ..lineTo(pos.dx + 7, pos.dy - 2)
        ..lineTo(pos.dx - 2, pos.dy - 2)
        ..close();
      canvas.drawPath(sail, Paint()..color = const Color(0xFFF5ECD7));
    }
  }

  void _paintShorelineFoam(Canvas canvas) {
    final pulse = sin(timeSeconds * 1.4) * 2.5;
    final shallowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22.0 + pulse
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0x444EB1C4);
    final foamPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0 + pulse * 0.5
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0x66EAF9FF);

    for (final p in state.provinces) {
      if (p.polygon.length < 3) continue;
      final path = _polygonPath(p.polygon);
      canvas.drawPath(path, shallowPaint);
      canvas.drawPath(path, foamPaint);
    }
  }

  void _paintProvinces25D(
    Canvas canvas,
    Map<String, Kingdom> kingdomById,
    AtlasLodTier lod,
  ) {
    final drawDepth = quality == AtlasQualityMode.high3D;

    if (drawDepth) {
      final cliffPaint = Paint()..color = const Color(0xFF473E33);
      final shadowPaint = Paint()..color = const Color(0x5A000000);
      for (final p in state.provinces) {
        if (p.polygon.length < 3) continue;
        final path = _polygonPath(p.polygon);
        canvas.save();
        canvas.translate(6, 13);
        canvas.drawPath(path, shadowPaint);
        canvas.restore();
        canvas.save();
        canvas.translate(2, 7);
        canvas.drawPath(path, cliffPaint);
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
        Biome.forest => const Color(0xFF39613B),
        Biome.desert => const Color(0xFFC29E5A),
        Biome.coast => const Color(0xFF6B929E),
        Biome.plains => const Color(0xFF7D9A4E),
      };

      final fill = Color.lerp(biomeTint, baseColor, 0.38) ?? baseColor;
      final litFill = Color.lerp(fill, const Color(0xFFFFF3D4), 0.14) ?? fill;
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [litFill, fill],
          ).createShader(path.getBounds()),
      );

      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = lod == AtlasLodTier.farKingdom ? 0.9 : 1.5
          ..color = const Color(0xAA16120D),
      );
    }
  }

  void _paintRoadsAndStreets(Canvas canvas) {
    final byId = <int, Province>{for (final p in state.provinces) p.id: p};
    final drawn = <String>{};

    final shoulder = Paint()
      ..color = const Color(0x883A2F22)
      ..strokeWidth = 5.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final cobble = Paint()
      ..color = const Color(0xAACAB893)
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (final p in state.provinces) {
      for (final nid in p.neighborIds) {
        final key = p.id < nid ? '${p.id}-$nid' : '$nid-${p.id}';
        if (!drawn.add(key)) continue;
        final np = byId[nid];
        if (np == null) continue;
        final mid = Offset.lerp(p.center, np.center, 0.5)! +
            Offset(((p.id % 5) - 2) * 5.0, ((nid % 5) - 2) * 5.0);
        final path = Path()
          ..moveTo(p.center.dx, p.center.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, np.center.dx, np.center.dy);
        canvas.drawPath(path, shoulder);
        canvas.drawPath(path, cobble);
      }
    }
  }

  void _paintBiomeLandmarks3D(Canvas canvas, AtlasLodTier lod) {
    if (lod == AtlasLodTier.farKingdom) return;
    final dense = lod == AtlasLodTier.closeTactical3D;

    for (final p in state.provinces) {
      final c = p.center;
      switch (p.biome) {
        case Biome.highland:
          _drawMountainPeak(canvas, c + const Offset(-26, -18), 1.0);
          _drawMountainPeak(canvas, c + const Offset(22, -12), 0.85);
          if (dense) {
            _drawMountainPeak(canvas, c + const Offset(-4, -26), 1.15);
            _drawMountainPeak(canvas, c + const Offset(-34, 10), 0.72);
          }
          break;
        case Biome.forest:
          _drawTree(canvas, c + const Offset(-24, -14), 1.0);
          _drawTree(canvas, c + const Offset(20, -10), 0.9);
          _drawTree(canvas, c + const Offset(-16, 16), 0.85);
          if (dense) {
            _drawTree(canvas, c + const Offset(26, 12), 1.05);
            _drawTree(canvas, c + const Offset(-32, 2), 0.8);
            _drawTree(canvas, c + const Offset(10, -24), 0.88);
          }
          break;
        case Biome.plains:
          if (dense) _drawWheatRows(canvas, c + const Offset(-26, 12));
          break;
        case Biome.desert:
          _drawDune(canvas, c + const Offset(-18, -14));
          if (dense) _drawOasis(canvas, c + const Offset(22, 14));
          break;
        case Biome.coast:
          if (dense) _drawHarborDock(canvas, c + const Offset(24, 16));
          break;
      }
    }
  }

  void _drawMountainPeak(Canvas canvas, Offset base, double scale) {
    final h = 22.0 * scale;
    final w = 24.0 * scale;
    canvas.drawOval(
      Rect.fromCenter(center: base + Offset(4 * scale, 2), width: w * 1.1, height: 6 * scale),
      Paint()..color = const Color(0x44000000),
    );
    final left = Path()
      ..moveTo(base.dx, base.dy - h)
      ..lineTo(base.dx - w / 2, base.dy)
      ..lineTo(base.dx, base.dy + 2)
      ..close();
    canvas.drawPath(left, Paint()..color = const Color(0xFF9C9488));
    final right = Path()
      ..moveTo(base.dx, base.dy - h)
      ..lineTo(base.dx + w / 2, base.dy)
      ..lineTo(base.dx, base.dy + 2)
      ..close();
    canvas.drawPath(right, Paint()..color = const Color(0xFF635B50));
    final snow = Path()
      ..moveTo(base.dx, base.dy - h)
      ..lineTo(base.dx - w * 0.22, base.dy - h * 0.56)
      ..lineTo(base.dx, base.dy - h * 0.62)
      ..lineTo(base.dx + w * 0.22, base.dy - h * 0.56)
      ..close();
    canvas.drawPath(snow, Paint()..color = const Color(0xFFF3EFE8));
  }

  void _drawTree(Canvas canvas, Offset base, double scale) {
    canvas.drawOval(
      Rect.fromCenter(center: base + Offset(3 * scale, 2), width: 12 * scale, height: 5 * scale),
      Paint()..color = const Color(0x44000000),
    );
    canvas.drawRect(
      Rect.fromCenter(center: base + Offset(0, -2 * scale), width: 2.6 * scale, height: 6 * scale),
      Paint()..color = const Color(0xFF4F341D),
    );
    final low = Path()
      ..moveTo(base.dx, base.dy - 14 * scale)
      ..lineTo(base.dx - 7 * scale, base.dy - 3 * scale)
      ..lineTo(base.dx + 7 * scale, base.dy - 3 * scale)
      ..close();
    canvas.drawPath(low, Paint()..color = const Color(0xFF234D26));
    final top = Path()
      ..moveTo(base.dx, base.dy - 20 * scale)
      ..lineTo(base.dx - 5.2 * scale, base.dy - 10 * scale)
      ..lineTo(base.dx + 5.2 * scale, base.dy - 10 * scale)
      ..close();
    canvas.drawPath(top, Paint()..color = const Color(0xFF3E783B));
  }

  void _drawWheatRows(Canvas canvas, Offset origin) {
    final p = Paint()
      ..color = const Color(0xAAE2BC54)
      ..strokeWidth = 2.0;
    for (var i = 0; i < 4; i++) {
      final y = origin.dy + i * 4.0;
      canvas.drawLine(Offset(origin.dx - 10, y), Offset(origin.dx + 10, y), p);
    }
  }

  void _drawDune(Canvas canvas, Offset origin) {
    final path = Path()
      ..moveTo(origin.dx - 16, origin.dy + 4)
      ..quadraticBezierTo(origin.dx - 2, origin.dy - 9, origin.dx + 16, origin.dy + 4);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x99E0B96B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );
  }

  void _drawOasis(Canvas canvas, Offset c) {
    canvas.drawOval(
      Rect.fromCenter(center: c, width: 16, height: 9),
      Paint()..color = const Color(0xFF3DA6B8),
    );
    _drawTree(canvas, c + const Offset(-7, -2), 0.55);
  }

  void _drawHarborDock(Canvas canvas, Offset c) {
    canvas.drawRect(
      Rect.fromLTWH(c.dx - 8, c.dy - 2, 16, 4),
      Paint()..color = const Color(0xFF6B4724),
    );
    canvas.drawRect(
      Rect.fromLTWH(c.dx + 4, c.dy - 6, 4, 12),
      Paint()..color = const Color(0xFF8A6035),
    );
  }

  void _paintTradeCaravans(Canvas canvas) {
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

      final prog = (timeSeconds * 0.22 + (t.id.hashCode % 100) / 100.0) % 1.0;
      final pos = Offset.lerp(a.center, b.center, prog)!;
      canvas.drawCircle(pos, 4.2, Paint()..color = const Color(0xFFFFD86B));
      canvas.drawCircle(
        pos,
        7.0,
        Paint()
          ..color = const Color(0x55FFD86B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
  }

  void _paintMidSettlements(
    Canvas canvas,
    Map<String, Kingdom> kingdomById,
    Set<int> warProvIds,
  ) {
    for (final p in state.provinces) {
      final c = p.center;
      final isWar = warProvIds.contains(p.id);
      canvas.drawCircle(
        c + const Offset(1, 2),
        p.isCapital ? 6.5 : 4.0,
        Paint()..color = const Color(0x55000000),
      );
      canvas.drawCircle(
        c,
        p.isCapital ? 6.2 : 3.8,
        Paint()
          ..color = isWar
              ? const Color(0xFFE05A47)
              : (p.isCapital
                  ? const Color(0xFFD4AF37)
                  : const Color(0xCCEDE2CC)),
      );
    }
  }

  void _paintCastlesAndVillages25D(
    Canvas canvas,
    Map<String, Kingdom> kingdomById,
    Set<int> warProvIds,
  ) {
    for (final p in state.provinces) {
      final c = p.center;
      final h = 11.0 + p.fortLevel * 5.0 + (p.isCapital ? 9.0 : 0.0);
      final w = 15.0 + p.fortLevel * 2.5;
      final owner = kingdomById[p.ownerId];
      final flagColor = owner != null
          ? Color(owner.colorValue)
          : const Color(0xFFD4AF37);

      _drawCottage(canvas, c + Offset(-w * 0.95, 6));
      _drawCottage(canvas, c + Offset(w * 0.78, 8));

      canvas.drawOval(
        Rect.fromCenter(
          center: c + const Offset(4, 6),
          width: w + 10,
          height: 9,
        ),
        Paint()..color = const Color(0x66000000),
      );
      canvas.drawRect(
        Rect.fromLTWH(c.dx - w / 2, c.dy - h, w * 0.56, h),
        Paint()..color = const Color(0xFFD9D0BF),
      );
      canvas.drawRect(
        Rect.fromLTWH(c.dx - w / 2 + w * 0.56, c.dy - h, w * 0.44, h),
        Paint()..color = const Color(0xFF988E7C),
      );
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromCenter(center: c + const Offset(-1, -4), width: 6, height: 8),
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF282019),
      );
      for (var i = 0; i < 3; i++) {
        canvas.drawRect(
          Rect.fromLTWH(c.dx - w / 2 + i * (w / 2.6), c.dy - h - 4, 4, 4),
          Paint()..color = const Color(0xFFE8E0CE),
        );
      }
      final poleTop = Offset(c.dx, c.dy - h - 16);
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
        ..lineTo(poleTop.dx + 12, poleTop.dy + 3 + wave)
        ..lineTo(poleTop.dx, poleTop.dy + 7.5)
        ..close();
      canvas.drawPath(flag, Paint()..color = flagColor);

      if (p.isCapital) {
        canvas.drawCircle(
          poleTop + const Offset(0, -3),
          3.4,
          Paint()..color = const Color(0xFFFFD86B),
        );
      }
      if (warProvIds.contains(p.id)) {
        canvas.drawCircle(
          c,
          w * 1.05,
          Paint()
            ..color = const Color(0x66E05A47)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }
    }
  }

  void _drawCottage(Canvas canvas, Offset c) {
    canvas.drawRect(
      Rect.fromCenter(center: c, width: 7, height: 5),
      Paint()..color = const Color(0xFFD6CBB4),
    );
    final roof = Path()
      ..moveTo(c.dx, c.dy - 6)
      ..lineTo(c.dx - 5, c.dy - 2)
      ..lineTo(c.dx + 5, c.dy - 2)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFF8C4A2E));
  }

  void _paintSiegeSmoke(Canvas canvas, Offset origin) {
    for (var i = 0; i < 4; i++) {
      final t = (timeSeconds * 0.65 + i * 0.25) % 1.0;
      final drift = Offset(sin(t * 6 + i) * 7.0, -t * 32.0);
      final radius = 4.5 + t * 8.5;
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

  void _paintCloudShadows(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0x16000000);
    for (var i = 0; i < 5; i++) {
      final x = ((i * 680.0 + timeSeconds * 32.0) % (size.width + 400)) - 200;
      final y = 260.0 + (i * 390.0) % (size.height - 400);
      canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: 320, height: 110), p);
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
    final count = quality == AtlasQualityMode.high3D ? 42 : 20;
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

  void _paintCompassRose(Canvas canvas, Offset center) {
    const r = 56.0;
    canvas.drawCircle(
      center,
      r,
      Paint()..color = const Color(0x6614110D),
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = const Color(0xAAD4AF37)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    final star = Path()
      ..moveTo(center.dx, center.dy - r + 8)
      ..lineTo(center.dx + 10, center.dy - 10)
      ..lineTo(center.dx + r - 8, center.dy)
      ..lineTo(center.dx + 10, center.dy + 10)
      ..lineTo(center.dx, center.dy + r - 8)
      ..lineTo(center.dx - 10, center.dy + 10)
      ..lineTo(center.dx - r + 8, center.dy)
      ..lineTo(center.dx - 10, center.dy - 10)
      ..close();
    canvas.drawPath(star, Paint()..color = const Color(0xCCD4AF37));
    canvas.drawCircle(center, 7, Paint()..color = const Color(0xFF14110D));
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

/// Subtle 3D tabletop perspective wrapper giving flat maps real depth.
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
