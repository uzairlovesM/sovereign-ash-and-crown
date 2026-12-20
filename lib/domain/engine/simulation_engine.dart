import 'dart:math';

import '../../core/rng/seeded_rng.dart';
import '../models/chronicle_event.dart';
import '../models/game_state.dart';
import '../models/kingdom.dart';
import '../models/province.dart';
import '../models/ruler.dart';
import '../models/treaty.dart';
import '../models/war.dart';
import 'ai_supreme_brain.dart';
import 'ai_supreme_simulation_bridge.dart';
import 'hybrid_world_tick.dart';
import 'relationship_engine.dart';

/// Pure deterministic turn simulator integrated with the v16 36-question
/// [AiSupremeBrain], [AiSupremeSimulationBridge], 0..100 [RelationshipMatrix],
/// and v17 [HybridWorldTickEngine].
class SimulationEngine {
  const SimulationEngine._();

  static const _seasons = ['Spring', 'Summer', 'Autumn', 'Winter'];

  /// Lightweight in-session caches keyed by game seed so existing callers
  /// of [advanceTurn] automatically keep AI grudges and 0..100 relationships.
  static final Map<int, AiMemoryBank> _memoryBySeed = <int, AiMemoryBank>{};
  static final Map<int, RelationshipMatrix> _relationsBySeed =
      <int, RelationshipMatrix>{};

  static AiMemoryBank memoryForSeed(int seed) =>
      _memoryBySeed[seed] ?? const AiMemoryBank();

  static void restoreMemory(int seed, AiMemoryBank memory) {
    _memoryBySeed[seed] = memory;
  }

  static void resetMemory(int seed) {
    _memoryBySeed.remove(seed);
  }

  static RelationshipMatrix relationsForSeed(int seed, {GameState? state}) {
    final existing = _relationsBySeed[seed];
    if (existing != null) return existing;
    if (state != null) {
      final seeded = RelationshipMatrix.fromGameState(state);
      _relationsBySeed[seed] = seeded;
      return seeded;
    }
    return const RelationshipMatrix();
  }

  static void restoreRelations(int seed, RelationshipMatrix matrix) {
    _relationsBySeed[seed] = matrix;
  }

  static void resetRelations(int seed) {
    _relationsBySeed.remove(seed);
  }

  /// Backward-compatible turn advance entrypoint wired directly into
  /// [AiSupremeSimulationBridge], [RelationshipMatrix], and [HybridWorldTickEngine].
  static GameState advanceTurn(GameState state) {
    final result = advanceTurnWithMemory(state, memoryForSeed(state.seed));
    _memoryBySeed[state.seed] = result.memory;
    return result.state;
  }

  /// Pure functional variant returning updated [GameState], [AiMemoryBank],
  /// and every [AiDecision] executed this turn, while live-syncing the
  /// 0..100 [RelationshipMatrix] and ticking [HybridWorldTickEngine].
  static AiTurnStepResult advanceTurnWithMemory(
    GameState state,
    AiMemoryBank memory,
  ) {
    final nextTurn = state.turn + 1;
    final rng = SeededRng(state.seed + nextTurn * 31);
    final newYear = 1142 + (nextTurn ~/ 4);
    final newSeason = _seasons[nextTurn % 4];
    final newChronicles = List<ChronicleEvent>.from(state.chronicles);
    final newLegacy = List<LegacyRecord>.from(state.legacy);
    var currentRelations = _relationsBySeed[state.seed] ??
        RelationshipMatrix.fromGameState(state);

    // Seasonal modifiers (Spring growth, Summer bounty, Autumn trade, Winter attrition)
    final goldSeasonMult = switch (newSeason) {
      'Autumn' => 1.12,
      'Winter' => 0.90,
      'Summer' => 1.05,
      _ => 1.0,
    };
    final grainSeasonMult = switch (newSeason) {
      'Summer' => 1.25,
      'Autumn' => 1.10,
      'Winter' => 0.72,
      _ => 1.0,
    };

    // 1. Update kingdom resources with seasonal economy curves
    var kingdoms = state.kingdoms.map((k) {
      final ownedCount = state.provincesOwnedBy(k.id).length;
      final goldDelta = (state.goldIncomeFor(k.id) * goldSeasonMult).round();
      final grainYield = (state.grainIncomeFor(k.id) * grainSeasonMult).round();
      final grainDelta = grainYield - ownedCount * 8;
      final manpowerGain = ownedCount * (newSeason == 'Winter' ? 35 : 55);
      return k.copyWith(
        treasury: (k.treasury + goldDelta).clamp(0, 999999),
        grain: (k.grain + grainDelta).clamp(0, 999999),
        manpower: k.manpower + manpowerGain,
      );
    }).toList();

    // 2. Update province unrest (transparent tax, fort & famine rules)
    var provinces = state.provinces.map((p) {
      final owner = kingdoms.firstWhere(
        (k) => k.id == p.ownerId,
        orElse: () => kingdoms.first,
      );
      final taxUnrest = switch (owner.taxLevel) {
        TaxLevel.low => -4,
        TaxLevel.balanced => -1,
        TaxLevel.harsh => 7,
      };
      final faminePenalty = owner.grain <= 0 ? 10 : 0;
      final winterPenalty = newSeason == 'Winter' && owner.grain < 40 ? 2 : 0;
      final fortRelief = -p.fortLevel;
      final delta = taxUnrest +
          faminePenalty +
          winterPenalty +
          fortRelief +
          rng.rangeInt(-1, 2);
      return p.copyWith(unrest: p.unrest + delta);
    }).toList();

    // 3. Check rebellion threshold (clearly reported with atmospheric context)
    final highUnrest = provinces
        .where((p) => p.ownerId == state.playerKingdomId && p.unrest >= 78)
        .toList();
    if (highUnrest.isNotEmpty && rng.chance(0.42)) {
      final targetProv = highUnrest.first;
      newChronicles.insert(
        0,
        ChronicleEvent(
          id: 'rebel_${nextTurn}_${targetProv.id}',
          turn: nextTurn,
          year: newYear,
          season: newSeason,
          title: 'Unrest Erupts in ${targetProv.name}',
          summary:
              'Despair over taxes and shortages (${targetProv.unrest}% unrest) sparked an uprising in ${targetProv.name}.',
          tone: EventTone.danger,
        ),
      );
      provinces = provinces
          .map((p) => p.id == targetProv.id
              ? p.copyWith(
                  unrest: 45,
                  population: (p.population * 0.94).round(),
                )
              : p)
          .toList();
    }

    // 4. Remove expired treaties
    final treaties =
        state.treaties.where((t) => t.expiresTurn > nextTurn).toList();

    // 5. Progress active wars, generate skirmishes & simulate AI-vs-AI fronts
    var wars = state.wars.map((w) {
      var updated = w;
      final involvesPlayer = w.attackerId == state.playerKingdomId ||
          w.defenderId == state.playerKingdomId;

      if (involvesPlayer) {
        if (updated.pendingBattleTitle == null && rng.chance(0.65)) {
          final target = provinces.firstWhere(
            (p) => p.id == updated.targetProvinceId,
            orElse: () => provinces.first,
          );
          updated = updated.copyWith(
            pendingBattleTitle: 'Skirmish at ${target.name}',
          );
        }
      } else {
        final attK = kingdoms.firstWhere(
          (k) => k.id == updated.attackerId,
          orElse: () => kingdoms.first,
        );
        final defK = kingdoms.firstWhere(
          (k) => k.id == updated.defenderId,
          orElse: () => kingdoms.first,
        );
        final tempState = state.copyWith(
          turn: nextTurn,
          kingdoms: kingdoms,
          provinces: provinces,
          treaties: treaties,
          wars: state.wars,
        );
        final attPow = AiSupremeBrain.computeMilitaryPower(tempState, attK);
        final defPow = AiSupremeBrain.computeMilitaryPower(tempState, defK);
        final ratio = attPow / max(1.0, defPow);
        final swing = ((ratio - 1.0) * 28).round() + rng.rangeInt(-8, 12);
        updated = updated.copyWith(warScore: updated.warScore + swing);
      }
      return updated;
    }).toList();

    // Resolve completed wars (warScore >= 100 or <= -100)
    final remainingWars = <WarState>[];
    var currentMemory = memory;
    for (final w in wars) {
      if (w.warScore >= 100 || w.warScore <= -100) {
        final winnerId = w.warScore >= 100 ? w.attackerId : w.defenderId;
        final loserId = winnerId == w.attackerId ? w.defenderId : w.attackerId;
        final target = provinces.firstWhere(
          (p) => p.id == w.targetProvinceId,
          orElse: () => provinces.first,
        );
        provinces = provinces
            .map((p) => p.id == target.id
                ? p.copyWith(ownerId: winnerId, unrest: 28)
                : p)
            .toList();
        currentMemory = currentMemory.recordEvent(
          sourceId: loserId,
          targetId: winnerId,
          grudgeDelta: 30,
          turn: nextTurn,
          reason: 'Lost ${target.name} in war',
          targetExpansionDelta: 12,
        );
        currentRelations = currentRelations.recordEvent(
          state: state.copyWith(
            turn: nextTurn,
            kingdoms: kingdoms,
            provinces: provinces,
          ),
          sourceId: loserId,
          targetId: winnerId,
          event: RelationshipEventType.annexedBorderProvince,
          customReason: 'Annexed ${target.name}',
        );
        final winnerK = kingdoms.firstWhere(
          (k) => k.id == winnerId,
          orElse: () => kingdoms.first,
        );
        newChronicles.insert(
          0,
          ChronicleEvent(
            id: 'peace_${nextTurn}_${w.id}',
            turn: nextTurn,
            year: newYear,
            season: newSeason,
            title: winnerId == state.playerKingdomId
                ? 'Victory: ${target.name} Annexed!'
                : (loserId == state.playerKingdomId
                    ? 'Defeat: ${target.name} Lost'
                    : '${winnerK.name} Annexes ${target.name}'),
            summary: winnerId == state.playerKingdomId
                ? 'Your banners now fly over ${target.name}. Peace returns across the border.'
                : (loserId == state.playerKingdomId
                    ? 'Enemy forces forced concessions and seized ${target.name}.'
                    : '${winnerK.name} raised its standards over ${target.name}, shifting the balance of power.'),
            tone: winnerId == state.playerKingdomId
                ? EventTone.triumph
                : (loserId == state.playerKingdomId
                    ? EventTone.danger
                    : EventTone.neutral),
          ),
        );
      } else {
        remainingWars.add(w);
      }
    }
    wars = remainingWars;

    // 6. Execute v16 36-question Supreme AI Brain for ALL non-player kingdoms
    final preAiState = state.copyWith(
      turn: nextTurn,
      provinces: provinces,
      kingdoms: kingdoms,
      treaties: treaties,
      wars: wars,
      chronicles: newChronicles,
      legacy: newLegacy,
    );
    final aiStep =
        AiSupremeSimulationBridge.runAllAiKingdoms(preAiState, currentMemory);

    kingdoms = List<Kingdom>.from(aiStep.state.kingdoms);
    provinces = List<Province>.from(aiStep.state.provinces);
    final postAiTreaties = List<Treaty>.from(aiStep.state.treaties);
    wars = List<WarState>.from(aiStep.state.wars);
    final postAiChronicles = List<ChronicleEvent>.from(aiStep.state.chronicles);
    currentMemory = aiStep.memory;

    // 6b. Reflect every AI decision live onto the 0..100 RelationshipMatrix
    for (final d in aiStep.decisions) {
      final targetId = d.targetKingdomId;
      if (targetId == null || targetId == d.actorId) continue;
      final eventType = switch (d.type) {
        AiActionType.declareWar => RelationshipEventType.declaredWar,
        AiActionType.exploitBackstab => RelationshipEventType.backstabAttack,
        AiActionType.proposePeace ||
        AiActionType.proposeWhitePeace =>
          RelationshipEventType.peaceTreaty,
        AiActionType.formCoalition ||
        AiActionType.proposeDefensivePact =>
          RelationshipEventType.defensivePact,
        AiActionType.proposeTrade => RelationshipEventType.tradeAgreement,
        AiActionType.conductEspionage => RelationshipEventType.spyCaught,
        _ => null,
      };
      if (eventType != null) {
        currentRelations = currentRelations.recordEvent(
          state: aiStep.state,
          sourceId: targetId,
          targetId: d.actorId,
          event: eventType,
          customReason: d.reason,
        );
      }
    }

    // 7. Age ruler yearly (every 4 turns) & handle succession
    final playerK = kingdoms.firstWhere((k) => k.id == state.playerKingdomId);
    var rulers = state.rulers;
    if (nextTurn % 4 == 0) {
      rulers = rulers
          .map((r) => r.copyWith(
                age: r.age + 1,
                heirAge: r.heirAge != null ? r.heirAge! + 1 : null,
              ))
          .toList();
      final pRuler = rulers.firstWhere((r) => r.id == playerK.rulerId);
      if (pRuler.age >= 68 && rng.chance(0.28)) {
        final ownedCount =
            provinces.where((p) => p.ownerId == state.playerKingdomId).length;
        newLegacy.insert(
          0,
          LegacyRecord(
            rulerName: pRuler.name,
            dynastyName: pRuler.dynastyName,
            yearsRuled: pRuler.age - 22,
            peakProvinces: ownedCount,
            score: ownedCount * 120 + playerK.prestige + pRuler.totalScore * 5,
            epitaph:
                'Remembered for steering House ${pRuler.dynastyName} through ash and iron.',
          ),
        );
        final heir = pRuler.copyWith(
          name: pRuler.heirName ?? 'Sovereign Aldric',
          age: (pRuler.heirAge ?? 20).clamp(16, 40),
          economy: (pRuler.economy + rng.rangeInt(-2, 2)).clamp(4, 18),
          war: (pRuler.war + rng.rangeInt(-2, 2)).clamp(4, 18),
          intrigue: (pRuler.intrigue + rng.rangeInt(-2, 2)).clamp(4, 18),
          learning: (pRuler.learning + rng.rangeInt(-2, 2)).clamp(4, 18),
          diplomacy: (pRuler.diplomacy + rng.rangeInt(-2, 2)).clamp(4, 18),
          heirName: 'Prince Rowan',
          heirAge: 1,
        );
        rulers = rulers.map((r) => r.id == pRuler.id ? heir : r).toList();
        postAiChronicles.insert(
          0,
          ChronicleEvent(
            id: 'succ_$nextTurn',
            turn: nextTurn,
            year: newYear,
            season: newSeason,
            title: 'A New Sovereign Ascends',
            summary:
                '${pRuler.name} has passed. ${heir.name} inherits the crown and dynasty motto.',
            tone: EventTone.diplomacy,
          ),
        );
      }
    }

    // 8. Periodic flavor event
    if (nextTurn % 5 == 0) {
      final flavor = rng.pick([
        (
          'Merchant Caravan Arrives',
          'Silk traders pay toll at your gates (+45 Gold).',
          EventTone.triumph,
          45,
          0,
        ),
        (
          'Bountiful Harvest',
          'Granaries brim before winter frost (+40 Grain).',
          EventTone.triumph,
          0,
          40,
        ),
        (
          'Court Whisper',
          'A rival envoy probed your council for weakness.',
          EventTone.diplomacy,
          0,
          0,
        ),
      ]);
      postAiChronicles.insert(
        0,
        ChronicleEvent(
          id: 'fl_$nextTurn',
          turn: nextTurn,
          year: newYear,
          season: newSeason,
          title: flavor.$1,
          summary: flavor.$2,
          tone: flavor.$3,
        ),
      );
      if (flavor.$4 > 0 || flavor.$5 > 0) {
        kingdoms = kingdoms
            .map((k) => k.isPlayer
                ? k.copyWith(
                    treasury: k.treasury + flavor.$4,
                    grain: k.grain + flavor.$5,
                  )
                : k)
            .toList();
      }
    }

    var finalState = state.copyWith(
      turn: nextTurn,
      provinces: provinces,
      kingdoms: kingdoms,
      rulers: rulers,
      treaties: postAiTreaties,
      wars: wars,
      chronicles: postAiChronicles.take(60).toList(),
      legacy: newLegacy,
    );

    // 9. Advance passive 0..100 relationship drift and sync legacy field
    currentRelations = currentRelations.advanceTurnDrift(
      finalState,
      aiMemory: currentMemory,
    );
    _relationsBySeed[state.seed] = currentRelations;
    finalState = finalState.copyWith(
      kingdoms: currentRelations.syncLegacyPlayerRelations(finalState),
    );

    // 10. Auto-tick v17 Hybrid World Systems (market, sieges, supply BFS, vassals, culture, timelapse)
    HybridWorldTickEngine.advanceTurn(finalState);

    return AiTurnStepResult(
      state: finalState,
      memory: currentMemory,
      decisions: aiStep.decisions,
    );
  }

  /// Clear factor breakdown explaining why a province has its current unrest.
  static List<({String label, int delta})> unrestBreakdown(
    Province province,
    Kingdom owner,
  ) {
    return [
      (
        label: 'Tax Policy (${owner.taxLevel.name})',
        delta: switch (owner.taxLevel) {
          TaxLevel.low => -4,
          TaxLevel.balanced => -1,
          TaxLevel.harsh => 7,
        },
      ),
      (
        label: 'Fort Garrison (Lvl ${province.fortLevel})',
        delta: -province.fortLevel,
      ),
      if (owner.grain <= 0) (label: 'Granary Famine', delta: 10),
    ];
  }
}
