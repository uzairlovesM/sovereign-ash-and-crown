import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/models/province.dart';

enum SquadKind {
  infantry('Infantry', Icons.shield_outlined, 1.0),
  cavalry('Cavalry', Icons.bolt_outlined, 1.28),
  archers('Archers', Icons.track_changes_outlined, 1.12),
  siege('Siege', Icons.precision_manufacturing_outlined, 1.35);

  const SquadKind(this.label, this.icon, this.powerMult);
  final String label;
  final IconData icon;
  final double powerMult;
}

enum BattleOrder { holdLine, advance, flankRight, volleyFire }

class BattleResult {
  const BattleResult({
    required this.playerWon,
    required this.warScoreSwing,
    required this.playerLosses,
    required this.enemyLosses,
  });

  final bool playerWon;
  final int warScoreSwing;
  final int playerLosses;
  final int enemyLosses;
}

/// Interactive 2.5D isometric tactical battlefield allowing the player to
/// issue live squad orders (Hold, Advance, Flank, Volley) before resolving a
/// clash with terrain elevation, morale, and flanking calculations.
class TacticalBattleCanvas extends StatefulWidget {
  const TacticalBattleCanvas({
    super.key,
    required this.battleTitle,
    required this.biome,
    required this.playerTroops,
    required this.enemyTroops,
    this.onResolved,
  });

  final String battleTitle;
  final Biome biome;
  final int playerTroops;
  final int enemyTroops;
  final ValueChanged<BattleResult>? onResolved;

  static Future<BattleResult?> show(
    BuildContext context, {
    required String battleTitle,
    required Biome biome,
    required int playerTroops,
    required int enemyTroops,
  }) {
    return showModalBottomSheet<BattleResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14110D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.88,
        child: TacticalBattleCanvas(
          battleTitle: battleTitle,
          biome: biome,
          playerTroops: playerTroops,
          enemyTroops: enemyTroops,
        ),
      ),
    );
  }

  @override
  State<TacticalBattleCanvas> createState() => _TacticalBattleCanvasState();
}

class _TacticalBattleCanvasState extends State<TacticalBattleCanvas>
    with SingleTickerProviderStateMixin {
  static const _gold = Color(0xFFD4AF37);
  static const _ink = Color(0xFFEDE2CC);
  static const _muted = Color(0xFFAA9C82);

  late final AnimationController _anim;
  BattleOrder _order = BattleOrder.holdLine;
  SquadKind _selectedSquad = SquadKind.cavalry;
  int _round = 1;
  late double _playerMorale;
  late double _enemyMorale;
  late int _pTroops;
  late int _eTroops;
  String _combatLog = 'Choose your formation order and strike.';

  @override
  void initState() {
    super.initState();
    _playerMorale = 100;
    _enemyMorale = 100;
    _pTroops = max(100, widget.playerTroops);
    _eTroops = max(100, widget.enemyTroops);
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  double get _terrainDefenseBonus => switch (widget.biome) {
        Biome.highland => 1.24,
        Biome.forest => 1.15,
        Biome.coast => 1.08,
        Biome.desert => 1.12,
        Biome.plains => 1.0,
      };

  void _executeRound() {
    HapticFeedback.mediumImpact();
    final rng = Random(_round * 131 + _pTroops);

    final orderBonus = switch (_order) {
      BattleOrder.holdLine => 1.06,
      BattleOrder.advance => 1.14,
      BattleOrder.flankRight => _selectedSquad == SquadKind.cavalry ? 1.32 : 1.18,
      BattleOrder.volleyFire => _selectedSquad == SquadKind.archers ? 1.28 : 1.10,
    };
    final pRisk = _order == BattleOrder.advance ? 1.15 : 0.94;

    final pStrength = _pTroops * _selectedSquad.powerMult * orderBonus * (_playerMorale / 100);
    final eStrength = _eTroops * _terrainDefenseBonus * (_enemyMorale / 100);

    final eLoss = max(25, ((pStrength / max(1.0, eStrength)) * 95 + rng.nextInt(35)).round());
    final pLoss = max(20, ((eStrength / max(1.0, pStrength)) * 75 * pRisk + rng.nextInt(25)).round());

    setState(() {
      _eTroops = max(0, _eTroops - eLoss);
      _pTroops = max(0, _pTroops - pLoss);
      _enemyMorale = (_enemyMorale - (eLoss / max(1, widget.enemyTroops)) * 135).clamp(0, 100);
      _playerMorale = (_playerMorale - (pLoss / max(1, widget.playerTroops)) * 105).clamp(0, 100);
      _combatLog =
          'Round $_round (${_selectedSquad.label} · ${_order.name}): Enemy −$eLoss, You −$pLoss.';
      _round++;
    });

    if (_eTroops <= 0 || _enemyMorale <= 12 || _pTroops <= 0 || _playerMorale <= 12) {
      final won = (_eTroops <= 0 || _enemyMorale <= 12) && _pTroops > 0;
      final res = BattleResult(
        playerWon: won,
        warScoreSwing: won ? 36 : -28,
        playerLosses: max(0, widget.playerTroops - _pTroops),
        enemyLosses: max(0, widget.enemyTroops - _eTroops),
      );
      widget.onResolved?.call(res);
      Navigator.of(context).maybePop(res);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: _gold.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.gps_fixed_outlined, color: _gold, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.battleTitle,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${widget.biome.name.toUpperCase()} · R$_round',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildMoraleRow('Your Host', _pTroops, _playerMorale, const Color(0xFFD4AF37)),
            const SizedBox(height: 6),
            _buildMoraleRow('Enemy Host', _eTroops, _enemyMorale, const Color(0xFFC94B3F)),
            const SizedBox(height: 10),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AnimatedBuilder(
                  animation: _anim,
                  builder: (_, __) => CustomPaint(
                    painter: _IsometricFieldPainter(
                      progress: _anim.value,
                      biome: widget.biome,
                      order: _order,
                      playerRatio: _pTroops / max(1, widget.playerTroops),
                      enemyRatio: _eTroops / max(1, widget.enemyTroops),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _combatLog,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: SquadKind.values.map((s) {
                final sel = _selectedSquad == s;
                return ChoiceChip(
                  selected: sel,
                  label: Text(s.label),
                  avatar: Icon(s.icon, size: 15, color: sel ? _gold : _muted),
                  selectedColor: _gold.withValues(alpha: 0.22),
                  backgroundColor: const Color(0xFF1F1912),
                  labelStyle: TextStyle(
                    color: sel ? _gold : _muted,
                    fontSize: 11,
                  ),
                  onSelected: (_) => setState(() => _selectedSquad = s),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                _orderBtn(BattleOrder.holdLine, 'Hold'),
                _orderBtn(BattleOrder.advance, 'Advance'),
                _orderBtn(BattleOrder.flankRight, 'Flank'),
                _orderBtn(BattleOrder.volleyFire, 'Volley'),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _gold,
                  foregroundColor: const Color(0xFF14110D),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: _executeRound,
                icon: const Icon(Icons.flash_on_outlined),
                label: const Text(
                  'Execute Tactical Order',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _orderBtn(BattleOrder order, String label) {
    final sel = _order == order;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: sel ? _gold : _muted,
        side: BorderSide(color: sel ? _gold : const Color(0xFF3E3224)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      onPressed: () => setState(() => _order = order),
      child: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }

  Widget _buildMoraleRow(String label, int troops, double morale, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 82,
          child: Text(label, style: const TextStyle(color: _ink, fontSize: 12)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: morale / 100.0,
              minHeight: 7,
              backgroundColor: const Color(0xFF0E0B08),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 56,
          child: Text(
            '$troops',
            textAlign: TextAlign.right,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _IsometricFieldPainter extends CustomPainter {
  const _IsometricFieldPainter({
    required this.progress,
    required this.biome,
    required this.order,
    required this.playerRatio,
    required this.enemyRatio,
  });

  final double progress;
  final Biome biome;
  final BattleOrder order;
  final double playerRatio;
  final double enemyRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final bgTop = switch (biome) {
      Biome.highland => const Color(0xFF4A4842),
      Biome.forest => const Color(0xFF233B25),
      Biome.desert => const Color(0xFF6B5430),
      Biome.coast => const Color(0xFF284252),
      Biome.plains => const Color(0xFF3E4A28),
    };
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bgTop, const Color(0xFF1A1610)],
        ).createShader(Offset.zero & size),
    );

    // Subtle isometric grid lines
    final grid = Paint()
      ..color = const Color(0x22D4AF37)
      ..strokeWidth = 1;
    for (var i = 0; i < 8; i++) {
      final y = size.height * (i / 7);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final lunge = sin(progress * pi) * 14.0;
    final pCount = max(1, (playerRatio * 5).ceil());
    final eCount = max(1, (enemyRatio * 5).ceil());

    // Player squads (gold shields on left)
    for (var i = 0; i < pCount; i++) {
      final base = Offset(
        size.width * 0.24 + (order == BattleOrder.advance ? lunge : 0),
        size.height * (0.20 + i * 0.15) + (order == BattleOrder.flankRight && i == 0 ? 22 : 0),
      );
      _drawUnitToken(canvas, base, const Color(0xFFD4AF37));
    }

    // Enemy squads (crimson shields on right)
    for (var i = 0; i < eCount; i++) {
      final base = Offset(
        size.width * 0.76 - lunge * 0.4,
        size.height * (0.20 + i * 0.15),
      );
      _drawUnitToken(canvas, base, const Color(0xFFC94B3F));
    }

    // Animated arrow volley arc
    if (order == BattleOrder.volleyFire) {
      final p = Offset(
        size.width * (0.25 + 0.50 * progress),
        size.height * (0.50 - sin(progress * pi) * 0.28),
      );
      canvas.drawCircle(p, 4.5, Paint()..color = const Color(0xFFFFE599));
    }
  }

  void _drawUnitToken(Canvas canvas, Offset c, Color color) {
    canvas.drawOval(
      Rect.fromCenter(center: c + const Offset(2, 10), width: 28, height: 10),
      Paint()..color = const Color(0x66000000),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: 26, height: 20),
        const Radius.circular(5),
      ),
      Paint()..color = color,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: 26, height: 20),
        const Radius.circular(5),
      ),
      Paint()
        ..color = const Color(0xFF14110D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _IsometricFieldPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.order != order ||
      oldDelegate.playerRatio != playerRatio ||
      oldDelegate.enemyRatio != enemyRatio;
}
