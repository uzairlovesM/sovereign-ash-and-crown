import 'dart:math';

import '../models/game_state.dart';
import '../models/kingdom.dart';
import '../models/province.dart';
import '../models/ruler.dart';
import '../models/treaty.dart';
import '../models/war.dart';

/// Action categories the Supreme AI Brain can evaluate and execute each tick.
enum AiActionType {
  declareWar,
  proposePeace,
  proposeWhitePeace,
  proposeAlliance,
  proposeDefensivePact,
  proposeTrade,
  offerTribute,
  buildBorderFort,
  lowerTaxes,
  raiseTaxes,
  balanceTaxes,
  stockpileGrain,
  stabilizeUnrest,
  conductEspionage,
  counterEspionage,
  holdDefensiveLine,
  exploitBackstab,
  formCoalition,
  prepareSuccession,
  consolidateRealm,
}

/// Long-term memory of grievances, betrayals, gifts, and wars per kingdom pair.
class AiGrudgeEntry {
  const AiGrudgeEntry({
    required this.sourceKingdomId,
    required this.targetKingdomId,
    required this.score,
    required this.lastEventTurn,
    required this.reason,
  });

  final String sourceKingdomId;
  final String targetKingdomId;
  final int score; // Positive = anger/grudge, Negative = gratitude/trust
  final int lastEventTurn;
  final String reason;

  AiGrudgeEntry decayedAt(int currentTurn) {
    final elapsed = (currentTurn - lastEventTurn).clamp(0, 10000);
    if (elapsed == 0 || score == 0) return this;
    final steps = elapsed ~/ 6;
    if (steps <= 0) return this;
    final decayed = score > 0 ? max(0, score - steps) : min(0, score + steps);
    return AiGrudgeEntry(
      sourceKingdomId: sourceKingdomId,
      targetKingdomId: targetKingdomId,
      score: decayed,
      lastEventTurn: lastEventTurn,
      reason: reason,
    );
  }

  AiGrudgeEntry addDelta(int delta, int turn, String newReason) {
    return AiGrudgeEntry(
      sourceKingdomId: sourceKingdomId,
      targetKingdomId: targetKingdomId,
      score: (score + delta).clamp(-100, 100),
      lastEventTurn: turn,
      reason: newReason,
    );
  }

  Map<String, dynamic> toJson() => {
        'src': sourceKingdomId,
        'dst': targetKingdomId,
        'score': score,
        'turn': lastEventTurn,
        'reason': reason,
      };

  factory AiGrudgeEntry.fromJson(Map<String, dynamic> json) => AiGrudgeEntry(
        sourceKingdomId: json['src'] as String,
        targetKingdomId: json['dst'] as String,
        score: json['score'] as int,
        lastEventTurn: json['turn'] as int,
        reason: json['reason'] as String,
      );
}

/// Persistent AI strategic memory tracked across turns.
class AiMemoryBank {
  const AiMemoryBank({
    this.grudges = const <String, AiGrudgeEntry>{},
    this.aggressiveExpansion = const <String, int>{},
    this.spyAlertLevel = const <String, int>{},
    this.warExhaustion = const <String, int>{},
  });

  final Map<String, AiGrudgeEntry> grudges;
  final Map<String, int> aggressiveExpansion; // kingdomId -> 0..100
  final Map<String, int> spyAlertLevel; // kingdomId -> 0..100
  final Map<String, int> warExhaustion; // kingdomId -> 0..100

  static String pairKey(String sourceId, String targetId) => '$sourceId->$targetId';

  int grudgeScore(String sourceId, String targetId, int currentTurn) {
    final entry = grudges[pairKey(sourceId, targetId)];
    if (entry == null) return 0;
    return entry.decayedAt(currentTurn).score;
  }

  int expansionThreatOf(String kingdomId) =>
      (aggressiveExpansion[kingdomId] ?? 0).clamp(0, 100);

  int spyAlertOf(String kingdomId) => (spyAlertLevel[kingdomId] ?? 0).clamp(0, 100);

  int exhaustionOf(String kingdomId) => (warExhaustion[kingdomId] ?? 0).clamp(0, 100);

  AiMemoryBank recordEvent({
    required String sourceId,
    required String targetId,
    required int grudgeDelta,
    required int turn,
    required String reason,
    int targetExpansionDelta = 0,
    int sourceSpyAlertDelta = 0,
  }) {
    final nextGrudges = Map<String, AiGrudgeEntry>.from(grudges);
    final key = pairKey(sourceId, targetId);
    final existing = nextGrudges[key]?.decayedAt(turn);
    nextGrudges[key] = existing != null
        ? existing.addDelta(grudgeDelta, turn, reason)
        : AiGrudgeEntry(
            sourceKingdomId: sourceId,
            targetKingdomId: targetId,
            score: grudgeDelta.clamp(-100, 100),
            lastEventTurn: turn,
            reason: reason,
          );

    final nextAe = Map<String, int>.from(aggressiveExpansion);
    if (targetExpansionDelta != 0) {
      nextAe[targetId] = ((nextAe[targetId] ?? 0) + targetExpansionDelta).clamp(0, 100);
    }

    final nextAlert = Map<String, int>.from(spyAlertLevel);
    if (sourceSpyAlertDelta != 0) {
      nextAlert[sourceId] =
          ((nextAlert[sourceId] ?? 0) + sourceSpyAlertDelta).clamp(0, 100);
    }

    return AiMemoryBank(
      grudges: nextGrudges,
      aggressiveExpansion: nextAe,
      spyAlertLevel: nextAlert,
      warExhaustion: warExhaustion,
    );
  }

  AiMemoryBank advanceTurnDecay(GameState state) {
    final nextAe = <String, int>{};
    for (final entry in aggressiveExpansion.entries) {
      final decayed = max(0, entry.value - (state.turn % 3 == 0 ? 1 : 0));
      if (decayed > 0) nextAe[entry.key] = decayed;
    }

    final nextAlert = <String, int>{};
    for (final entry in spyAlertLevel.entries) {
      final decayed = max(0, entry.value - 2);
      if (decayed > 0) nextAlert[entry.key] = decayed;
    }

    final nextExhaustion = <String, int>{};
    for (final k in state.kingdoms) {
      final atWar = state.wars.any((w) => w.attackerId == k.id || w.defenderId == k.id);
      final current = warExhaustion[k.id] ?? 0;
      final updated = atWar ? min(100, current + 4) : max(0, current - 6);
      if (updated > 0) nextExhaustion[k.id] = updated;
    }

    return AiMemoryBank(
      grudges: grudges,
      aggressiveExpansion: nextAe,
      spyAlertLevel: nextAlert,
      warExhaustion: nextExhaustion,
    );
  }
}

/// Complete threat, logistics, and balance-of-power telemetry for one AI kingdom.
class AiSituationReport {
  const AiSituationReport({
    required this.kingdomId,
    required this.ownedProvinces,
    required this.borderEnemyIds,
    required this.activeWarCount,
    required this.militaryPower,
    required this.goldNet,
    required this.grainNet,
    required this.averageUnrest,
    required this.highestUnrestProvince,
    required this.weakestBorderFort,
    required this.hegemonId,
    required this.warExhaustion,
    required this.isWinterOrAutumn,
    required this.isBankruptcyRisk,
    required this.isFamineRisk,
    required this.isSuccessionFragile,
    required this.isEncircled,
  });

  final String kingdomId;
  final List<Province> ownedProvinces;
  final Set<String> borderEnemyIds;
  final int activeWarCount;
  final double militaryPower;
  final int goldNet;
  final int grainNet;
  final double averageUnrest;
  final Province? highestUnrestProvince;
  final Province? weakestBorderFort;
  final String? hegemonId;
  final int warExhaustion;
  final bool isWinterOrAutumn;
  final bool isBankruptcyRisk;
  final bool isFamineRisk;
  final bool isSuccessionFragile;
  final bool isEncircled;
}

/// Scored candidate decision produced by the Supreme AI Brain.
class AiDecision {
  const AiDecision({
    required this.actorId,
    required this.type,
    required this.utility,
    required this.reason,
    this.targetKingdomId,
    this.targetProvinceId,
    this.spyWhisper,
  });

  final String actorId;
  final AiActionType type;
  final double utility;
  final String reason;
  final String? targetKingdomId;
  final int? targetProvinceId;
  final String? spyWhisper; // Fog-of-war atmospheric rumor (no cheat-sheet advice)
}

/// Pure, deterministic 36-question Grand Strategy AI Brain.
///
/// Covers 6 intelligence domains (6 questions each):
/// 1. Military & Operational Tactics (Q1–Q6)
/// 2. Diplomacy, Alliances & Coalitions (Q7–Q12)
/// 3. Economy, Famine & Logistics (Q13–Q18)
/// 4. Internal Stability & Succession (Q19–Q24)
/// 5. Espionage & Counter-Intelligence (Q25–Q30)
/// 6. Personality, Ruler Stats & Memory (Q31–Q36)
class AiSupremeBrain {
  const AiSupremeBrain._();

  // Q1–Q6: Biome terrain defense multipliers (highland/forest punish attackers).
  static double biomeDefenseMultiplier(Biome biome) {
    return switch (biome) {
      Biome.highland => 1.38,
      Biome.forest => 1.24,
      Biome.coast => 1.12,
      Biome.desert => 1.18,
      Biome.plains => 1.0,
    };
  }

  // Q31: Computes true kingdom military power combining manpower, forts, economy, and ruler martial.
  static double computeMilitaryPower(GameState state, Kingdom k) {
    final ruler = _rulerFor(state, k);
    final owned = state.provincesOwnedBy(k.id);
    if (owned.isEmpty) return 0;

    final fortDefense = owned.fold<double>(0, (s, p) => s + p.fortLevel * 22.0);
    final manpowerPower = k.manpower * 0.42;
    final warChestPower = min(k.treasury, 1200) * 0.16;
    final martialBonus = (ruler?.war ?? 8) * 18.0;
    final unrestPenalty =
        owned.fold<double>(0, (s, p) => s + p.unrest) / owned.length * 1.4;
    final faminePenalty = k.grain <= 0 ? 110.0 : (k.grain < 40 ? 45.0 : 0.0);

    return max(25.0, manpowerPower + fortDefense + warChestPower + martialBonus - unrestPenalty - faminePenalty);
  }

  // Q7: Identifies if any kingdom has grown into a threatening continental hegemon.
  static String? detectHegemon(GameState state) {
    if (state.provinces.isEmpty || state.kingdoms.length < 3) return null;
    final totalProvs = state.provinces.length;
    String? leaderId;
    int leaderCount = 0;

    for (final k in state.kingdoms) {
      final count = state.provincesOwnedBy(k.id).length;
      if (count > leaderCount) {
        leaderCount = count;
        leaderId = k.id;
      }
    }

    if (leaderId != null && leaderCount / totalProvs >= 0.30) {
      return leaderId;
    }
    return null;
  }

  static Ruler? _rulerFor(GameState state, Kingdom k) {
    for (final r in state.rulers) {
      if (r.id == k.rulerId) return r;
    }
    return null;
  }

  static bool _hasActiveTreaty(
    GameState state,
    String a,
    String b,
    List<TreatyClause> clauses,
  ) {
    return state.treaties.any((t) =>
        t.involves(a) &&
        t.involves(b) &&
        t.expiresTurn > state.turn &&
        t.clauses.any(clauses.contains));
  }

  static bool _areAtWar(GameState state, String a, String b) {
    return state.wars.any((w) =>
        (w.attackerId == a && w.defenderId == b) ||
        (w.attackerId == b && w.defenderId == a));
  }

  // Q13–Q24: Builds full situational awareness snapshot for an AI kingdom.
  static AiSituationReport analyzeSituation(
    GameState state,
    Kingdom k,
    AiMemoryBank memory,
  ) {
    final owned = state.provincesOwnedBy(k.id);
    final byId = <int, Province>{for (final p in state.provinces) p.id: p};
    final borderEnemies = <String>{};
    Province? highestUnrest;
    Province? weakestBorderFort;

    for (final p in owned) {
      if (highestUnrest == null || p.unrest > highestUnrest.unrest) {
        highestUnrest = p;
      }
      var isBorder = false;
      for (final nid in p.neighborIds) {
        final neighbor = byId[nid];
        if (neighbor != null && neighbor.ownerId != k.id) {
          isBorder = true;
          borderEnemies.add(neighbor.ownerId);
        }
      }
      if (isBorder &&
          (weakestBorderFort == null || p.fortLevel < weakestBorderFort.fortLevel)) {
        weakestBorderFort = p;
      }
    }

    final avgUnrest = owned.isEmpty
        ? 0.0
        : owned.fold<int>(0, (s, p) => s + p.unrest) / owned.length;
    final activeWars =
        state.wars.where((w) => w.attackerId == k.id || w.defenderId == k.id).length;
    final goldNet = state.goldIncomeFor(k.id) - owned.length * 4 - activeWars * 18;
    final grainNet = state.grainIncomeFor(k.id) - owned.length * 8;
    final ruler = _rulerFor(state, k);
    final isWinterOrAutumn = state.season == 'Autumn' || state.season == 'Winter';
    final isBankruptcyRisk = k.treasury < 65 || (goldNet < 0 && k.treasury < 140);
    final isFamineRisk = k.grain < 45 || (grainNet < 0 && k.grain < 95);
    final isSuccessionFragile =
        ruler != null && (ruler.age >= 60 || (ruler.heirAge ?? 0) < 16);
    final isEncircled = borderEnemies.length >= 3 && owned.length <= 6;

    return AiSituationReport(
      kingdomId: k.id,
      ownedProvinces: owned,
      borderEnemyIds: borderEnemies,
      activeWarCount: activeWars,
      militaryPower: computeMilitaryPower(state, k),
      goldNet: goldNet,
      grainNet: grainNet,
      averageUnrest: avgUnrest,
      highestUnrestProvince: highestUnrest,
      weakestBorderFort: weakestBorderFort,
      hegemonId: detectHegemon(state),
      warExhaustion: memory.exhaustionOf(k.id),
      isWinterOrAutumn: isWinterOrAutumn,
      isBankruptcyRisk: isBankruptcyRisk,
      isFamineRisk: isFamineRisk,
      isSuccessionFragile: isSuccessionFragile,
      isEncircled: isEncircled,
    );
  }

  /// Ranks every valid strategic decision for [k] using 36-question utility math.
  static List<AiDecision> evaluateDecisions(
    GameState state,
    Kingdom k,
    AiMemoryBank memory,
  ) {
    final report = analyzeSituation(state, k, memory);
    if (report.ownedProvinces.isEmpty) {
      return const [];
    }

    final ruler = _rulerFor(state, k);
    final decisions = <AiDecision>[];
    final aggroBias = switch (k.personality) {
      AiPersonality.expansionist => 22.0,
      AiPersonality.greedy => 6.0,
      AiPersonality.paranoid => -6.0,
      AiPersonality.honorable => -12.0,
    };
    final econBias = switch (k.personality) {
      AiPersonality.greedy => 24.0,
      AiPersonality.honorable => 10.0,
      AiPersonality.paranoid => 8.0,
      AiPersonality.expansionist => -2.0,
    };
    final paranoidBias = switch (k.personality) {
      AiPersonality.paranoid => 26.0,
      AiPersonality.honorable => 6.0,
      AiPersonality.greedy => 4.0,
      AiPersonality.expansionist => -4.0,
    };

    // 1. Q13 & Q14: Emergency Famine Relief & Winter Grain Stockpiling
    if (report.isFamineRisk) {
      final urgency = (k.grain <= 10 ? 96.0 : 72.0) + (report.isWinterOrAutumn ? 14.0 : 0.0);
      decisions.add(AiDecision(
        actorId: k.id,
        type: AiActionType.stockpileGrain,
        utility: urgency,
        reason: 'Granary reserves critically low before ${state.season} consumption.',
        spyWhisper: 'Quartermasters in ${k.name} are quietly buying grain carts at dusk.',
      ));
    }

    // 2. Q15 & Q19: Tax Optimization (unrest vs treasury vs war chest)
    if (report.averageUnrest >= 50 && k.taxLevel != TaxLevel.low) {
      decisions.add(AiDecision(
        actorId: k.id,
        type: AiActionType.lowerTaxes,
        utility: 68.0 + (report.averageUnrest - 50) * 1.1,
        reason: 'Average unrest (${report.averageUnrest.round()}%) risks widespread rebellion.',
      ));
    } else if (report.isBankruptcyRisk && report.averageUnrest < 46 && k.taxLevel != TaxLevel.harsh) {
      decisions.add(AiDecision(
        actorId: k.id,
        type: AiActionType.raiseTaxes,
        utility: 62.0 + econBias * 0.6,
        reason: 'Treasury buffer depleted; emergency harsh taxation protects solvency.',
      ));
    } else if (!report.isBankruptcyRisk && report.averageUnrest < 36 && k.taxLevel != TaxLevel.balanced) {
      decisions.add(AiDecision(
        actorId: k.id,
        type: AiActionType.balanceTaxes,
        utility: 46.0 + econBias * 0.3,
        reason: 'Economy stabilized; returning to balanced taxation.',
      ));
    }

    // 3. Q20: Rebel Suppression & Internal Stability Priority
    final hotProv = report.highestUnrestProvince;
    if (hotProv != null && hotProv.unrest >= 62) {
      decisions.add(AiDecision(
        actorId: k.id,
        type: AiActionType.stabilizeUnrest,
        utility: 74.0 + (hotProv.unrest - 62) * 0.9,
        targetProvinceId: hotProv.id,
        reason: '${hotProv.name} nears rebellion (${hotProv.unrest}% unrest).',
      ));
    }

    // 4. Q16 & Q5: Border Fortification at Choke Points
    final weakFort = report.weakestBorderFort;
    if (weakFort != null &&
        weakFort.fortLevel < 4 &&
        k.treasury >= 120 &&
        !report.isBankruptcyRisk) {
      final utility = 44.0 +
          paranoidBias * 0.9 +
          (report.borderEnemyIds.length * 7.0) +
          (report.hegemonId != null && report.hegemonId != k.id ? 14.0 : 0.0);
      decisions.add(AiDecision(
        actorId: k.id,
        type: AiActionType.buildBorderFort,
        utility: utility,
        targetProvinceId: weakFort.id,
        reason: 'Fortifying exposed frontier ${weakFort.name} (Lvl ${weakFort.fortLevel}).',
        spyWhisper: 'Stone masons have been marched toward the frontier walls of ${weakFort.name}.',
      ));
    }

    // 5. Q6 & Q10: Active War Peace / White Peace Evaluation
    for (final w in state.wars) {
      if (w.attackerId != k.id && w.defenderId != k.id) continue;
      final isAttacker = w.attackerId == k.id;
      final myScore = isAttacker ? w.warScore : -w.warScore;
      final otherId = isAttacker ? w.defenderId : w.attackerId;

      if (myScore <= -45 || report.warExhaustion >= 72 || (report.isFamineRisk && myScore < 20)) {
        decisions.add(AiDecision(
          actorId: k.id,
          type: AiActionType.proposePeace,
          utility: 78.0 + report.warExhaustion * 0.35 + (myScore < -60 ? 20.0 : 0.0),
          targetKingdomId: otherId,
          reason: 'War exhaustion (${report.warExhaustion}%) or adverse warScore ($myScore) compels peace.',
          spyWhisper: 'Sealed envoys from ${k.name} ride under a pale banner seeking terms.',
        ));
      } else if (state.turn - w.startedTurn >= 16 && myScore.abs() < 18) {
        decisions.add(AiDecision(
          actorId: k.id,
          type: AiActionType.proposeWhitePeace,
          utility: 64.0 + econBias * 0.3,
          targetKingdomId: otherId,
          reason: 'Prolonged stalemate drains manpower without strategic progress.',
        ));
      }
    }

    // 6. Q21: Fragile Succession Guard
    if (report.isSuccessionFragile && report.activeWarCount == 0) {
      decisions.add(AiDecision(
        actorId: k.id,
        type: AiActionType.prepareSuccession,
        utility: 54.0 + (ruler?.learning ?? 8) * 1.1,
        reason: 'Aging sovereign or young heir demands dynastic caution.',
      ));
    }

    // 7. Q25–Q28: Espionage & Counter-Intelligence
    final spyAlert = memory.spyAlertOf(k.id);
    if (spyAlert >= 45) {
      decisions.add(AiDecision(
        actorId: k.id,
        type: AiActionType.counterEspionage,
        utility: 52.0 + spyAlert * 0.45 + paranoidBias * 0.5,
        reason: 'Elevated foreign spy activity detected inside the court.',
      ));
    }

    // 8. Evaluate each neighboring / rival kingdom (War, Backstab, Coalition, Trade, Alliance, Spy)
    final byId = <int, Province>{for (final p in state.provinces) p.id: p};
    for (final target in state.kingdoms) {
      if (target.id == k.id) continue;
      final targetProvs = state.provincesOwnedBy(target.id);
      if (targetProvs.isEmpty) continue;

      final isNeighbor = report.borderEnemyIds.contains(target.id);
      final atWar = _areAtWar(state, k.id, target.id);
      final protectedByTreaty = _hasActiveTreaty(
        state,
        k.id,
        target.id,
        const [TreatyClause.truce, TreatyClause.alliance, TreatyClause.defensivePact],
      );
      final hasTrade = _hasActiveTreaty(
        state,
        k.id,
        target.id,
        const [TreatyClause.tradeAgreement],
      );

      final targetPower = computeMilitaryPower(state, target);
      final powerRatio = report.militaryPower / max(1.0, targetPower);
      final grudge = memory.grudgeScore(k.id, target.id, state.turn);
      final targetAe = memory.expansionThreatOf(target.id);
      final targetInOtherWar =
          state.wars.any((w) => (w.attackerId == target.id || w.defenderId == target.id) && !atWar);

      // Q7 & Q8: Anti-Hegemon Coalition / Defensive Pact
      final isThreateningHegemon = report.hegemonId == target.id || targetAe >= 45;
      if (isThreateningHegemon && target.id != k.id && !protectedByTreaty) {
        final potentialAlly = state.kingdoms.firstWhere(
          (o) =>
              o.id != k.id &&
              o.id != target.id &&
              state.provincesOwnedBy(o.id).isNotEmpty &&
              !_areAtWar(state, k.id, o.id),
          orElse: () => k,
        );
        if (potentialAlly.id != k.id) {
          decisions.add(AiDecision(
            actorId: k.id,
            type: AiActionType.formCoalition,
            utility: 58.0 + targetAe * 0.55 + paranoidBias * 0.6,
            targetKingdomId: potentialAlly.id,
            reason: 'Balancing against rising power ${target.name} (AE $targetAe).',
            spyWhisper: 'Whispers speak of ${k.name} seeking pact-brothers against ${target.name}.',
          ));
        }
      }

      // Q11: Profitable Trade Agreements
      if (isNeighbor && !atWar && !hasTrade && grudge < 25) {
        decisions.add(AiDecision(
          actorId: k.id,
          type: AiActionType.proposeTrade,
          utility: 38.0 + econBias * 0.8 + ((ruler?.economy ?? 8) * 1.1) - max(0, grudge) * 0.6,
          targetKingdomId: target.id,
          reason: 'Mutual border trade enriches both treasuries.',
        ));
      }

      // Q26: Espionage against wealthy/hostile rivals
      if (!atWar && (grudge >= 18 || isThreateningHegemon) && (ruler?.intrigue ?? 8) >= 9) {
        decisions.add(AiDecision(
          actorId: k.id,
          type: AiActionType.conductEspionage,
          utility: 36.0 + (ruler?.intrigue ?? 8) * 2.0 + grudge * 0.35 + (isThreateningHegemon ? 16.0 : 0.0),
          targetKingdomId: target.id,
          reason: 'Covert weakening of rival ${target.name} avoids open war costs.',
          spyWhisper: 'Unmarked riders crossed out of ${k.name} carrying ciphered scrolls.',
        ));
      }

      // Q1–Q4 & Q9: Smart War Declaration & Opportunistic Backstab
      final canConsiderWar = isNeighbor &&
          !atWar &&
          !protectedByTreaty &&
          report.activeWarCount == 0 && // Q2: Never open suicidal 2-front war
          !report.isFamineRisk && // Q3: Never march starving
          !report.isBankruptcyRisk && // Q15: Never invade bankrupt
          report.averageUnrest < 52 && // Q20: Don't invade while burning inside
          report.warExhaustion < 45 &&
          !report.isSuccessionFragile;

      if (canConsiderWar) {
        // Choose optimal border target province (rich yield + low fort + manageable terrain)
        Province? bestTarget;
        double bestTargetScore = -999;
        for (final ownedProv in report.ownedProvinces) {
          for (final nid in ownedProv.neighborIds) {
            final cand = byId[nid];
            if (cand == null || cand.ownerId != target.id) continue;
            final terrainPenalty = (biomeDefenseMultiplier(cand.biome) - 1.0) * 60.0;
            final value = (cand.goldYield * 1.4) +
                (cand.grainYield * 1.1) +
                (cand.isCapital ? 35.0 : 0.0) -
                (cand.fortLevel * 16.0) -
                terrainPenalty;
            if (value > bestTargetScore) {
              bestTargetScore = value;
              bestTarget = cand;
            }
          }
        }

        if (bestTarget != null) {
          // Account for coalition/honor deterrence (player dread & diplomacy)
          final deterrence = target.isPlayer ? (target.dread * 0.32) : 0.0;
          final requiredRatio = k.personality == AiPersonality.expansionist ? 1.08 : 1.28;
          if (powerRatio >= requiredRatio) {
            final backstabBonus = targetInOtherWar ? 24.0 : 0.0;
            final utility = 34.0 +
                aggroBias +
                (powerRatio - requiredRatio) * 32.0 +
                grudge * 0.45 +
                backstabBonus +
                ((ruler?.war ?? 8) * 1.2) -
                deterrence +
                bestTargetScore * 0.12;

            decisions.add(AiDecision(
              actorId: k.id,
              type: targetInOtherWar ? AiActionType.exploitBackstab : AiActionType.declareWar,
              utility: utility,
              targetKingdomId: target.id,
              targetProvinceId: bestTarget.id,
              reason: targetInOtherWar
                  ? 'Opportunistic strike on ${bestTarget.name} while ${target.name} fights elsewhere (ratio ${powerRatio.toStringAsFixed(2)}x).'
                  : 'Favorable force ratio (${powerRatio.toStringAsFixed(2)}x) to seize ${bestTarget.name}.',
              spyWhisper: 'Blacksmiths in ${k.name} work past midnight forging spearheads facing ${bestTarget.name}.',
            ));
          } else if (powerRatio < 0.72 && k.personality != AiPersonality.expansionist) {
            decisions.add(AiDecision(
              actorId: k.id,
              type: AiActionType.proposeDefensivePact,
              utility: 50.0 + paranoidBias * 0.65,
              targetKingdomId: target.id,
              reason: 'Outgunned by ${target.name}; seeking deterrence pact.',
            ));
          }
        }
      }
    }

    // Fallback safe action: internal consolidation
    decisions.add(AiDecision(
      actorId: k.id,
      type: AiActionType.consolidateRealm,
      utility: 22.0 + econBias * 0.25,
      reason: 'Maintaining garrisons, roads, and diplomatic readiness.',
    ));

    decisions.sort((a, b) => b.utility.compareTo(a.utility));
    return decisions;
  }

  /// Picks the single highest-utility decision for [k].
  static AiDecision chooseBestAction(
    GameState state,
    Kingdom k,
    AiMemoryBank memory,
  ) {
    final ranked = evaluateDecisions(state, k, memory);
    if (ranked.isEmpty) {
      return AiDecision(
        actorId: k.id,
        type: AiActionType.consolidateRealm,
        utility: 0,
        reason: 'Realm holds no provinces.',
      );
    }
    return ranked.first;
  }
}
