import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../domain/engine/battle_resolver.dart';
import '../../domain/models/province.dart';
import '../../domain/models/war.dart';
import '../game/game_controller.dart';

enum WarFormation {
  vanguard('Vanguard Assault', 'High shock power, heavier losses', 0),
  shieldWall('Shield Wall', 'Steadfast defense, minimal casualties', 1),
  flankAmbush('Flank Ambush', 'Devastating in forests & highlands', 2);

  const WarFormation(this.label, this.desc, this.optionIndex);
  final String label;
  final String desc;
  final int optionIndex;
}

/// Player-controlled Tactical War Command Room modal.
/// Lets the player inspect terrain, pick battle formation, commit reserves,
/// and command the engagement directly with live feedback.
class TacticalWarSheet extends ConsumerStatefulWidget {
  const TacticalWarSheet({super.key, required this.war});

  final WarState war;

  static Future<void> show(BuildContext context, WarState war) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => TacticalWarSheet(war: war),
    );
  }

  @override
  ConsumerState<TacticalWarSheet> createState() => _TacticalWarSheetState();
}

class _TacticalWarSheetState extends ConsumerState<TacticalWarSheet> {
  WarFormation _formation = WarFormation.shieldWall;
  bool _commitReserves = false;
  String? _lastReport;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameControllerProvider);
    final liveWar = state.wars.firstWhere(
      (w) => w.id == widget.war.id,
      orElse: () => widget.war,
    );
    final prov = state.provinces.firstWhere(
      (p) => p.id == liveWar.targetProvinceId,
      orElse: () => state.provinces.first,
    );
    final enemyId = liveWar.attackerId == state.playerKingdomId
        ? liveWar.defenderId
        : liveWar.attackerId;
    final enemy = state.kingdoms.firstWhere((k) => k.id == enemyId);
    final playerScore = liveWar.attackerId == state.playerKingdomId
        ? liveWar.warScore
        : -liveWar.warScore;

    final playerForce =
        state.playerKingdom.manpower + (_commitReserves ? 220 : 0);
    final enemyForce = enemy.manpower + prov.fortLevel * 120;
    final ratio =
        (playerForce / (playerForce + enemyForce)).clamp(0.1, 0.9);
    final terrainNote = switch (prov.biome) {
      Biome.highland => 'Highland Ridge (+Fort Defense)',
      Biome.forest => 'Dense Forest (+Ambush Advantage)',
      Biome.plains => 'Open Plains (+Cavalry Charge)',
      Biome.coast => 'Coastal Cliff (Flank Restricted)',
      Biome.desert => 'Arid Basin (Attrition Risk)',
    };

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 22),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.gavel_rounded, color: SovereignColors.crimson),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'War Command: ${prov.name}',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              Text('vs ${enemy.name}  •  $terrainNote'),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Your Host: $playerForce', style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('Enemy: $enemyForce', style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: ratio,
                minHeight: 10,
                borderRadius: BorderRadius.circular(8),
                color: SovereignColors.emerald,
                backgroundColor: SovereignColors.crimson.withValues(alpha: 0.45),
              ),
              const SizedBox(height: 8),
              Text('War Score: $playerScore / 100'),
              const SizedBox(height: 12),
              Text(
                'Choose Battle Formation',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 6),
              ...WarFormation.values.map(
                (f) => RadioListTile<WarFormation>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: f,
                  groupValue: _formation,
                  title: Text(f.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(f.desc),
                  onChanged: (v) {
                    if (v != null) setState(() => _formation = v);
                  },
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Commit Royal Reserves (+220 force)'),
                subtitle: const Text('Higher victory odds at steeper manpower risk.'),
                value: _commitReserves,
                onChanged: (v) => setState(() => _commitReserves = v),
              ),
              if (_lastReport != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: SovereignColors.obsidian.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: SovereignColors.gold.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(_lastReport!),
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    HapticFeedback.heavyImpact();
                    final baseOpt = BattleResolver.options[_formation.optionIndex];
                    final res = ref
                        .read(gameControllerProvider.notifier)
                        .resolveBattleChoice(liveWar.id, baseOpt);
                    setState(() {
                      _lastReport =
                          '${res.narrative} (${res.scoreDelta >= 0 ? '+' : ''}${res.scoreDelta} score, -${res.manpowerLoss} troops)';
                    });
                  },
                  icon: const Icon(Icons.flash_on_rounded),
                  label: const Text('Execute Engagement'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
