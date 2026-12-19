import 'package:flutter/material.dart';

import '../../domain/engine/hybrid_world_systems.dart';
import '../../domain/models/game_state.dart';
import '../../domain/models/province.dart';
import 'atlas_3d_lod_painter.dart';

/// Full-screen interactive 2.5D/3D Atlas viewer wrapping [Atlas3DLodPainter],
/// pinch-to-zoom LOD switching, subtle 3D tabletop tilt, quality presets, and
/// live province supply/defense inspection.
class Atlas3DViewerScreen extends StatefulWidget {
  const Atlas3DViewerScreen({
    super.key,
    required this.state,
  });

  final GameState state;

  static Future<void> open(BuildContext context, GameState state) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Atlas3DViewerScreen(state: state),
      ),
    );
  }

  @override
  State<Atlas3DViewerScreen> createState() => _Atlas3DViewerScreenState();
}

class _Atlas3DViewerScreenState extends State<Atlas3DViewerScreen>
    with SingleTickerProviderStateMixin {
  static const _gold = Color(0xFFD4AF37);
  static const _ink = Color(0xFFEDE2CC);
  static const _muted = Color(0xFFAA9C82);
  static const _mapSize = Size(3200, 2200);

  late final AnimationController _ticker;
  final TransformationController _transform = TransformationController();

  AtlasQualityMode _quality = AtlasQualityMode.high3D;
  bool _tilt3D = true;
  double _zoom = 1.0;
  int? _selectedProvinceId;

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();
    _transform.addListener(_onTransformChanged);
  }

  void _onTransformChanged() {
    final scale = _transform.value.getMaxScaleOnAxis();
    if ((scale - _zoom).abs() > 0.04) {
      setState(() => _zoom = scale);
    }
  }

  @override
  void dispose() {
    _transform.removeListener(_onTransformChanged);
    _transform.dispose();
    _ticker.dispose();
    super.dispose();
  }

  Province? _findNearestProvince(Offset scenePos) {
    Province? best;
    double bestDist = 90.0;
    for (final p in widget.state.provinces) {
      final d = (p.center - scenePos).distance;
      if (d < bestDist) {
        bestDist = d;
        best = p;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final lod = resolveAtlasLod(_zoom, _quality);
    final lodLabel = switch (lod) {
      AtlasLodTier.farKingdom => 'FAR · REALMS',
      AtlasLodTier.midProvince => 'MID · TRADE',
      AtlasLodTier.closeTactical3D => 'CLOSE · 3D CASTLES',
    };
    final selectedProv = _selectedProvinceId == null
        ? null
        : widget.state.provinces.firstWhere(
            (p) => p.id == _selectedProvinceId,
            orElse: () => widget.state.provinces.first,
          );

    return Scaffold(
      backgroundColor: const Color(0xFF0A141D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14110D),
        foregroundColor: _ink,
        title: const Text(
          '2.5D Grand Atlas',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Toggle 3D Tilt',
            onPressed: () => setState(() => _tilt3D = !_tilt3D),
            icon: Icon(
              _tilt3D ? Icons.view_in_ar_rounded : Icons.map_outlined,
              color: _tilt3D ? _gold : _muted,
            ),
          ),
          PopupMenuButton<AtlasQualityMode>(
            tooltip: 'Graphics Quality',
            color: const Color(0xFF1E1912),
            icon: const Icon(Icons.tune_outlined, color: _gold),
            onSelected: (q) => setState(() => _quality = q),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: AtlasQualityMode.high3D,
                child: Text('High 3D', style: TextStyle(color: _ink)),
              ),
              PopupMenuItem(
                value: AtlasQualityMode.balanced,
                child: Text('Balanced', style: TextStyle(color: _ink)),
              ),
              PopupMenuItem(
                value: AtlasQualityMode.batterySaver,
                child: Text('Battery Saver', style: TextStyle(color: _ink)),
              ),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Atlas3DViewport(
              tiltEnabled: _tilt3D,
              child: InteractiveViewer(
                transformationController: _transform,
                constrained: false,
                minScale: 0.25,
                maxScale: 3.0,
                boundaryMargin: const EdgeInsets.all(600),
                child: GestureDetector(
                  onTapUp: (details) {
                    final prov = _findNearestProvince(details.localPosition);
                    setState(() => _selectedProvinceId = prov?.id);
                  },
                  child: AnimatedBuilder(
                    animation: _ticker,
                    builder: (_, __) => CustomPaint(
                      size: _mapSize,
                      painter: Atlas3DLodPainter(
                        state: widget.state,
                        zoom: _zoom,
                        timeSeconds: _ticker.value * 24.0,
                        quality: _quality,
                        selectedProvinceId: _selectedProvinceId,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xCC14110D),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _gold.withValues(alpha: 0.5)),
              ),
              child: Text(
                '$lodLabel · ${_zoom.toStringAsFixed(2)}× · ${widget.state.season}',
                style: const TextStyle(
                  color: _gold,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (selectedProv != null)
            Positioned(
              left: 14,
              right: 14,
              bottom: 16,
              child: _buildProvinceCard(selectedProv),
            ),
        ],
      ),
    );
  }

  Widget _buildProvinceCard(Province p) {
    final supply = SupplyEngine.checkSupply(widget.state, p.id);
    final owner = widget.state.kingdoms.firstWhere(
      (k) => k.id == p.ownerId,
      orElse: () => widget.state.playerKingdom,
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xEE1A1510),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _gold.withValues(alpha: 0.55)),
      ),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 44,
            decoration: BoxDecoration(
              color: Color(owner.colorValue),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${p.name} · ${owner.name}',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${p.biome.name.toUpperCase()} · Fort Lvl ${p.fortLevel} · Gold +${p.goldYield} · Grain +${p.grainYield}',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
                const SizedBox(height: 2),
                Text(
                  supply.isConnectedToCapital
                      ? 'Supply Line: Connected (${supply.hopDistance} hops)'
                      : 'Supply Line: CUT OFF (-${supply.attritionPerTurn} attrition/turn)',
                  style: TextStyle(
                    color: supply.isConnectedToCapital
                        ? const Color(0xFF5FB878)
                        : const Color(0xFFE05A47),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _selectedProvinceId = null),
            icon: const Icon(Icons.close, color: _muted, size: 18),
          ),
        ],
      ),
    );
  }
}
