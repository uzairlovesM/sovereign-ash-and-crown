import 'dart:math';

import '../models/game_state.dart';
import '../models/kingdom.dart';
import '../models/province.dart';
import '../models/ruler.dart';

/// Real daily calendar clock: 1 second (1x speed) = 1 Day.
/// 30 Days = 1 Month (economy settlement), 360 Days = 1 Year (aging/harvest).
class GameClock {
  const GameClock(this.totalDays);
  final int totalDays;

  int get year => 1142 + (totalDays ~/ 360);
  int get month => ((totalDays % 360) ~/ 30) + 1;
  int get day => (totalDays % 30) + 1;
  bool get isMonthEnd => totalDays > 0 && totalDays % 30 == 0;
  bool get isYearEnd => totalDays > 0 && totalDays % 360 == 0;

  String get monthName => const [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ][month - 1];

  String get formatted => '$day $monthName $year';
}

/// Real independent Army unit stationed at a province on the continent map.
class ArmyUnit {
  const ArmyUnit({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.provinceId,
    required this.troops,
    required this.morale,
    required this.commanderWar,
  });

  final String id;
  final String name;
  final String ownerId;
  final int provinceId;
  final int troops;
  final int morale;
  final int commanderWar;

  double get monthlyUpkeep => troops * 0.045;

  ArmyUnit copyWith({
    int? provinceId,
    int? troops,
    int? morale,
    int? commanderWar,
  }) {
    return ArmyUnit(
      id: id,
      name: name,
      ownerId: ownerId,
      provinceId: provinceId ?? this.provinceId,
      troops: (troops ?? this.troops).clamp(0, 50000),
      morale: (morale ?? this.morale).clamp(0, 100),
      commanderWar: commanderWar ?? this.commanderWar,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'owner': ownerId,
        'prov': provinceId,
        'troops': troops,
        'morale': morale,
        'cmd': commanderWar,
      };

  factory ArmyUnit.fromJson(Map<String, dynamic> json) => ArmyUnit(
        id: json['id'] as String,
        name: json['name'] as String,
        ownerId: json['owner'] as String,
        provinceId: json['prov'] as int,
        troops: json['troops'] as int,
        morale: json['morale'] as int,
        commanderWar: json['cmd'] as int,
      );
}

enum TechBranch { civic, military, statecraft }

/// Real prerequisite-gated technology node (start at Tier 0 — nothing free).
class TechNode {
  const TechNode({
    required this.id,
    required this.branch,
    required this.tier,
    required this.name,
    required this.effect,
    required this.researchCost,
    this.requiresId,
  });

  final String id;
  final TechBranch branch;
  final int tier;
  final String name;
  final String effect;
  final double researchCost;
  final String? requiresId;
}

class ResearchTree {
  const ResearchTree._();

  static const List<TechNode> nodes = [
    TechNode(
      id: 'coinage',
      branch: TechBranch.civic,
      tier: 1,
      name: 'Standard Coinage',
      effect: '+10% tax efficiency',
      researchCost: 120,
    ),
    TechNode(
      id: 'crop_rotation',
      branch: TechBranch.civic,
      tier: 2,
      name: 'Three-Field Rotation',
      effect: '+18% grain yield',
      researchCost: 240,
      requiresId: 'coinage',
    ),
    TechNode(
      id: 'guild_charters',
      branch: TechBranch.civic,
      tier: 3,
      name: 'Guild Charters',
      effect: '+25% trade route gold',
      researchCost: 420,
      requiresId: 'crop_rotation',
    ),
    TechNode(
      id: 'central_bank',
      branch: TechBranch.civic,
      tier: 4,
      name: 'Royal Treasury House',
      effect: '-15% fort & army upkeep',
      researchCost: 680,
      requiresId: 'guild_charters',
    ),
    TechNode(
      id: 'militia_drill',
      branch: TechBranch.military,
      tier: 1,
      name: 'Levy Drill Manual',
      effect: '+10% army combat power',
      researchCost: 130,
    ),
    TechNode(
      id: 'masonry_forts',
      branch: TechBranch.military,
      tier: 2,
      name: 'Stone Masonry',
      effect: 'Unlocks Fort Level 3 & +15% defense',
      researchCost: 260,
      requiresId: 'militia_drill',
    ),
    TechNode(
      id: 'heavy_cavalry',
      branch: TechBranch.military,
      tier: 3,
      name: 'Heavy Shock Cavalry',
      effect: '+18% flank attack on plains',
      researchCost: 450,
      requiresId: 'masonry_forts',
    ),
    TechNode(
      id: 'standing_army',
      branch: TechBranch.military,
      tier: 4,
      name: 'Professional Standing Corps',
      effect: '+20% morale recovery & max Fort 4',
      researchCost: 720,
      requiresId: 'heavy_cavalry',
    ),
    TechNode(
      id: 'royal_scribes',
      branch: TechBranch.statecraft,
      tier: 1,
      name: 'Royal Scribes',
      effect: '+20% daily research speed',
      researchCost: 110,
    ),
    TechNode(
      id: 'diplomatic_corps',
      branch: TechBranch.statecraft,
      tier: 2,
      name: 'Sworn Envoys',
      effect: '+10 treaty acceptance score',
      researchCost: 230,
      requiresId: 'royal_scribes',
    ),
    TechNode(
      id: 'spy_network',
      branch: TechBranch.statecraft,
      tier: 3,
      name: 'Shadow Chancellery',
      effect: '+15% espionage success',
      researchCost: 410,
      requiresId: 'diplomatic_corps',
    ),
    TechNode(
      id: 'imperial_law',
      branch: TechBranch.statecraft,
      tier: 4,
      name: 'Codex of the Sovereign',
      effect: '-25% realm unrest & +15% legacy',
      researchCost: 700,
      requiresId: 'spy_network',
    ),
  ];

  static bool canResearch(TechNode node, Set<String> unlocked) {
    if (unlocked.contains(node.id)) return false;
    if (node.requiresId == null) return true;
    return unlocked.contains(node.requiresId);
  }
}

/// Unified pure economic calculations — single source of truth for UI & sim.
class EconomyMath {
  const EconomyMath._();

  static ({
    double taxIncome,
    double tradeIncome,
    double fortUpkeep,
    double armyUpkeep,
    double netGold,
    double netGrain,
    double dailyResearch,
  }) computeMonthlyLedger({
    required GameState state,
    required Kingdom kingdom,
    required Ruler ruler,
    required List<ArmyUnit> armies,
    required Set<String> unlockedTech,
  }) {
    final owned = state.provincesOwnedBy(kingdom.id);
    final taxMult = switch (kingdom.taxLevel) {
      TaxLevel.low => 0.72,
      TaxLevel.balanced => 1.0,
      TaxLevel.harsh => 1.34,
    };
    final ecoBonus = 1.0 + (ruler.economy * 0.025);
    final techTax = unlockedTech.contains('coinage') ? 1.10 : 1.0;
    final techTrade = unlockedTech.contains('guild_charters') ? 1.25 : 1.0;
    final techGrain = unlockedTech.contains('crop_rotation') ? 1.18 : 1.0;
    final upkeepMult = unlockedTech.contains('central_bank') ? 0.85 : 1.0;
    final techResearch = unlockedTech.contains('royal_scribes') ? 1.20 : 1.0;

    final rawTax = owned.fold<double>(0, (s, p) => s + p.goldYield * 0.55);
    final taxIncome = rawTax * taxMult * ecoBonus * techTax;
    final tradeIncome = owned.length * 2.2 * techTrade +
        state.treaties.where((t) => t.involves(kingdom.id)).length * 14.0;
    final fortUpkeep =
        owned.fold<double>(0, (s, p) => s + max(0, p.fortLevel - 1) * 4.5) *
            upkeepMult;
    final armyUpkeep =
        armies.fold<double>(0, (s, a) => s + a.monthlyUpkeep) * upkeepMult;
    final netGold = taxIncome + tradeIncome - fortUpkeep - armyUpkeep;

    final grainGross =
        owned.fold<double>(0, (s, p) => s + p.grainYield * 0.75) * techGrain;
    final grainUse = owned.fold<double>(0, (s, p) => s + p.population / 320.0) +
        armies.fold<double>(0, (s, a) => s + a.troops / 180.0);
    final netGrain = grainGross - grainUse;

    final dailyResearch = (1.2 + ruler.learning * 0.28) * techResearch;

    return (
      taxIncome: taxIncome,
      tradeIncome: tradeIncome,
      fortUpkeep: fortUpkeep,
      armyUpkeep: armyUpkeep,
      netGold: netGold,
      netGrain: netGrain,
      dailyResearch: dailyResearch,
    );
  }
}

/// Deterministic combat resolution factoring terrain, fort level, morale,
/// commander War skill, and unlocked military tech.
class CombatMath {
  const CombatMath._();

  static double effectiveStrength({
    required ArmyUnit army,
    required Biome terrain,
    required int fortLevel,
    required bool isDefender,
    required Set<String> unlockedTech,
  }) {
    final moraleFactor = 0.55 + (army.morale / 100.0) * 0.55;
    final commanderFactor = 1.0 + (army.commanderWar * 0.03);
    final techDrill = unlockedTech.contains('militia_drill') ? 1.10 : 1.0;
    final cavalryBonus = (!isDefender &&
            terrain == Biome.plains &&
            unlockedTech.contains('heavy_cavalry'))
        ? 1.18
        : 1.0;
    final terrainDefense = isDefender
        ? switch (terrain) {
            Biome.highland => 1.28,
            Biome.forest => 1.18,
            Biome.coast => 1.12,
            _ => 1.0,
          }
        : 1.0;
    final fortBonus = isDefender
        ? 1.0 +
            (fortLevel - 1) *
                (unlockedTech.contains('masonry_forts') ? 0.15 : 0.10)
        : 1.0;

    return army.troops *
        moraleFactor *
        commanderFactor *
        techDrill *
        cavalryBonus *
        terrainDefense *
        fortBonus;
  }
}

/// Deep multi-factor weighted-utility AI decision maker with:
/// - Coalition awareness (won't attack recklessly when threatened)
/// - Bankruptcy guard (cuts spending if treasury < 60g)
/// - Peace fatigue & war exhaustion
/// - Opportunistic alliance seeking & border fortification
enum AiAction {
  lowerTax,
  raiseTax,
  fortifyBorder,
  recruitArmy,
  seekAlliance,
  attackWeak,
  peace,
}

class UtilityAiEngine {
  const UtilityAiEngine._();

  static AiAction chooseBestAction({
    required Kingdom kingdom,
    required double avgUnrest,
    required double netGold,
    required int totalTroops,
    required bool atWar,
    required bool hasWeakNeighbor,
    int warExhaustion = 0,
    bool threatenedByGiant = false,
  }) {
    final bankruptRisk = kingdom.treasury < 60 || netGold < -25;
    final scores = <AiAction, double>{
      AiAction.lowerTax: avgUnrest >= 45 ? avgUnrest * 1.45 : 10,
      AiAction.raiseTax:
          (bankruptRisk || kingdom.treasury < 110) && avgUnrest < 42 ? 84 : 12,
      AiAction.fortifyBorder: !bankruptRisk && kingdom.treasury >= 170
          ? (kingdom.personality == AiPersonality.paranoid || threatenedByGiant
              ? 88
              : 54)
          : 5,
      AiAction.recruitArmy:
          !bankruptRisk && totalTroops < 1000 && kingdom.treasury >= 115
              ? (threatenedByGiant ? 86 : 74)
              : 18,
      AiAction.seekAlliance:
          !atWar && threatenedByGiant && totalTroops < 1200 ? 90 : 16,
      AiAction.attackWeak: !atWar &&
              !bankruptRisk &&
              !threatenedByGiant &&
              hasWeakNeighbor &&
              totalTroops >= 1050
          ? (kingdom.personality == AiPersonality.expansionist ? 92 : 48)
          : 10,
      AiAction.peace:
          atWar && (totalTroops < 420 || warExhaustion >= 65) ? 96 : 0,
    };
    final best = scores.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return best.key;
  }
}
