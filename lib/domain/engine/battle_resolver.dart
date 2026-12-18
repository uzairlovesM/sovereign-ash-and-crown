import '../../core/rng/seeded_rng.dart';
import '../models/ruler.dart';
import '../models/war.dart';

class BattleResolution {
  const BattleResolution({
    required this.scoreDelta,
    required this.manpowerLoss,
    required this.narrative,
    required this.succeeded,
  });

  final int scoreDelta;
  final int manpowerLoss;
  final String narrative;
  final bool succeeded;
}

/// Interactive Battle Decision Cards so wars feel active & tactical
/// instead of passive auto-resolve (fixing a top Clovis player complaint).
class BattleResolver {
  const BattleResolver._();

  static const List<BattleOption> options = [
    BattleOption(
      id: 'flank_charge',
      label: 'Risky Flank Charge',
      riskTag: 'HIGH RISK',
      description: 'Commit heavy cavalry through the ridge. Huge war score swing if victorious.',
      scoreSwing: 32,
      manpowerCost: 190,
    ),
    BattleOption(
      id: 'hold_bridge',
      label: 'Hold the Stone Bridge',
      riskTag: 'BALANCED',
      description: 'Anchor spearmen behind terrain and bleed the enemy vanguard steadily.',
      scoreSwing: 18,
      manpowerCost: 95,
    ),
    BattleOption(
      id: 'night_raid',
      label: 'Night Sapper Raid',
      riskTag: 'INTRIGUE',
      description: 'Sabotage enemy grain wagons before dawn to break morale without open battle.',
      scoreSwing: 24,
      manpowerCost: 65,
    ),
  ];

  static BattleResolution resolve({
    required BattleOption option,
    required Ruler playerRuler,
    required int seed,
  }) {
    final rng = SeededRng(seed);
    final skillBonus = switch (option.id) {
      'flank_charge' => playerRuler.war * 0.035,
      'night_raid' => playerRuler.intrigue * 0.04,
      _ => (playerRuler.war + playerRuler.learning) * 0.02,
    };
    final baseChance = switch (option.id) {
      'flank_charge' => 0.42,
      'night_raid' => 0.50,
      _ => 0.68,
    };
    final succeeded = rng.chance((baseChance + skillBonus).clamp(0.2, 0.9));

    if (succeeded) {
      return BattleResolution(
        scoreDelta: option.scoreSwing,
        manpowerLoss: (option.manpowerCost * 0.65).round(),
        narrative: '${option.label} succeeded! Enemy banners shattered across the field.',
        succeeded: true,
      );
    }
    return BattleResolution(
      scoreDelta: -(option.scoreSwing * 0.55).round(),
      manpowerLoss: (option.manpowerCost * 1.15).round(),
      narrative: '${option.label} faltered under fierce counter-fire. Retreated to regroup.',
      succeeded: false,
    );
  }
}
