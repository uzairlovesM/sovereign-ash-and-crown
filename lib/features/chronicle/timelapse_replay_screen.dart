import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/engine/hybrid_world_systems.dart';
import '../../domain/engine/hybrid_world_tick.dart';
import '../../domain/models/game_state.dart';
import '../../domain/models/kingdom.dart';

/// Animated campaign border timelapse replay player with Play/Pause and timeline scrubbing.
class TimelapseReplayScreen extends StatefulWidget {
  const TimelapseReplayScreen({
    super.key,
    required this.state,
    this.frames,
  });

  final GameState state;
  final List<TimelapseFrame>? frames;

  static Future<void> open(
    BuildContext context,
    GameState state, {
    List<TimelapseFrame>? frames,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TimelapseReplayScreen(state: state, frames: frames),
      ),
    );
  }

  @override
  State<TimelapseReplayScreen> createState() => _TimelapseReplayScreenState();
}

class _TimelapseReplayScreenState extends State<TimelapseReplayScreen> {
  static const _gold = Color(0xFFD4AF37);
  static const _ink = Color(0xFFEDE2CC);
  static const _muted = Color(0xFFAA9C82);

  late final List<TimelapseFrame> _frames;
  int _index = 0;
  Timer? _timer;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    final source = widget.frames ??
        HybridWorldTickEngine.snapshotFor(widget.state).timelapse;
    _frames = source.isNotEmpty
        ? source
        : [TimelapseEngine.capture(widget.state)];
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _togglePlay() {
    if (_playing) {
      _timer?.cancel();
      setState(() => _playing = false);
      return;
    }
    if (_index >= _frames.length - 1) {
      _index = 0;
    }
    setState(() => _playing = true);
    _timer = Timer.periodic(const Duration(milliseconds: 550), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_index >= _frames.length - 1) {
        t.cancel();
        setState(() => _playing = false);
        return;
      }
      setState(() => _index++);
    });
  }

  @override
  Widget build(BuildContext context) {
    final frame = _frames[_index];
    final kingdomById = <String, Kingdom>{
      for (final k in widget.state.kingdoms) k.id: k,
    };
    final counts = <String, int>{};
    for (final ownerId in frame.ownerByProvinceId.values) {
      counts[ownerId] = (counts[ownerId] ?? 0) + 1;
    }
    final ranked = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      backgroundColor: const Color(0xFF0E141C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14110D),
        foregroundColor: _ink,
        title: const Text(
          'Campaign Timelapse Replay',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Text(
                    'Year ${frame.year} · Turn ${frame.turn}',
                    style: const TextStyle(
                      color: _gold,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_index + 1} / ${_frames.length}',
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    color: const Color(0xFF0B1622),
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: SizedBox(
                        width: 3200,
                        height: 2200,
                        child: CustomPaint(
                          painter: _TimelapseMapPainter(
                            state: widget.state,
                            frame: frame,
                            kingdomById: kingdomById,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: ranked.length,
                itemBuilder: (_, i) {
                  final entry = ranked[i];
                  final k = kingdomById[entry.key];
                  final color = Color(k?.colorValue ?? 0xFF888888);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            k?.name ?? entry.key,
                            style: const TextStyle(color: _ink, fontSize: 12),
                          ),
                        ),
                        Text(
                          '${entry.value} provs',
                          style: const TextStyle(color: _muted, fontSize: 12),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
              color: const Color(0xFF14110D),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _togglePlay,
                    icon: Icon(
                      _playing ? Icons.pause_circle_filled : Icons.play_circle_fill,
                      color: _gold,
                      size: 38,
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      value: _index.toDouble(),
                      min: 0,
                      max: (_frames.length - 1).clamp(0, 9999).toDouble(),
                      divisions: _frames.length > 1 ? _frames.length - 1 : null,
                      activeColor: _gold,
                      inactiveColor: const Color(0xFF3A3022),
                      onChanged: (v) {
                        _timer?.cancel();
                        setState(() {
                          _playing = false;
                          _index = v.round();
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelapseMapPainter extends CustomPainter {
  const _TimelapseMapPainter({
    required this.state,
    required this.frame,
    required this.kingdomById,
  });

  final GameState state;
  final TimelapseFrame frame;
  final Map<String, Kingdom> kingdomById;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in state.provinces) {
      if (p.polygon.length < 3) continue;
      final path = Path()..moveTo(p.polygon.first.dx, p.polygon.first.dy);
      for (var i = 1; i < p.polygon.length; i++) {
        path.lineTo(p.polygon[i].dx, p.polygon[i].dy);
      }
      path.close();

      final ownerId = frame.ownerByProvinceId[p.id] ?? p.ownerId;
      final color = Color(kingdomById[ownerId]?.colorValue ?? 0xFF5A5144);
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.92));
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = const Color(0xAA16120D),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TimelapseMapPainter oldDelegate) =>
      oldDelegate.frame.turn != frame.turn;
}
