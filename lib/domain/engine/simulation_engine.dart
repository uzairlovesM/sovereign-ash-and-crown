import '../../core/rng/seeded_rng.dart';
import '../models/chronicle_event.dart';
import '../models/game_state.dart';
import '../models/kingdom.dart';
import '../models/province.dart';
import '../models/ruler.dart';
import '../models/treaty.dart';
import '../models/war.dart';

/// Pure deterministic turn simulator with TRUE living AI:
/// - AI kingdoms dynamically balance taxes, fortify borders, and manage unrest
/// - AI vs AI wars & border annexations reshape the continent organically
/// - AI counter-pushes in wars based on manpower and ruler War stat
/// - Seasonal economy curves, dread deterrence & multi-generation succession
class SimulationEngine {
  const SimulationEngine._();

  static const List<String> _seasons = ['Spring', 'Summer', 'Autumn', 'Winter'];

  static GameState advanceTurn(GameState state) {
    final nextTurn = state.turn + 1;
    final rng = SeededRng(state.seed + nextTurn * 31);
    final newYear = 1142 + (nextTurn ~/ 4);
    final seasonIdx = nextTurn % 4;
    final newSeason = _seasons[seasonIdx];
    final newChronicles = List<ChronicleEvent>.from(state.chronicles);
    final newLegacy = List<LegacyRecord>.from(state.legacy);

    // Seasonal economic multipliers
    final seasonGoldMult = seasonIdx == 1 ? 1.10 : 1.0; // Summer Trade
    final seasonGrainMult = switch (seasonIdx) {
      0 => 1.10, // Spring Planting
      2 => 1.15, // Autumn Harvest
      3 => 0.88, // Winter Frost
      _ => 1.0,
    };

    // 1. Update kingdom resources + Smart AI tax balancing
    var kingdoms = state.kingdoms.map((k) {
      final owned = state.provincesOwnedBy(k.id);
      final goldDelta = (state.goldIncomeFor(k.id) * seasonGoldMult).round();
      final grainDelta =
          (state.grainIncomeFor(k.id) * seasonGrainMult).round() -
              owned.length * 8;
      final manpowerGain = owned.length * 55;
      var updatedTax = k.taxLevel;
      if (!k.isPlayer) {
        final avgUnrest = owned.isEmpty
            ? 0
            : owned.fold<int>(0, (s, p) => s + p.unrest) / owned.length;
        if (avgUnrest >= 50) {
          updatedTax = TaxLevel.low;
        } else if (k.treasury < 110 && k.personality == AiPersonality.greedy) {
          updatedTax = TaxLevel.harsh;
        } else {
          updatedTax = TaxLevel.balanced;
        }
      }
      return k.copyWith(
        treasury: (k.treasury + goldDelta).clamp(0, 999999),
        grain: (k.grain + grainDelta).clamp(0, 999999),
        manpower: k.manpower + manpowerGain,
        taxLevel: updatedTax,
      );
    }).toList();

    // 2. Update province unrest (transparent tax, dread deterrence & famine)
    final playerK = kingdoms.firstWhere((k) => k.id == state.playerKingdomId);
    final taxUnrest = switch (playerK.taxLevel) {
      TaxLevel.low => -4,
      TaxLevel.balanced => -1,
      TaxLevel.harsh => 7,
    };
    final faminePenalty = playerK.grain <= 0 ? 10 : 0;
    final dreadRelief = playerK.dread >= 50 ? -2 : 0;

    var provinces = state.provinces.map((p) {
      if (p.ownerId != state.playerKingdomId) {
        final owner = kingdoms.firstWhere((k) => k.id == p.ownerId);
        final aiTaxDelta = switch (owner.taxLevel) {
          TaxLevel.low => -3,
          TaxLevel.balanced => -1,
          TaxLevel.harsh => 4,
        };
        return p.copyWith(
          unrest: p.unrest + aiTaxDelta + rng.rangeInt(-2, 2),
        );
      }
      final fortRelief = -p.fortLevel;
      final delta = taxUnrest +
          faminePenalty +
          fortRelief +
          dreadRelief +
          rng.rangeInt(-1, 2);
      return p.copyWith(unrest: p.unrest + delta);
    }).toList();

    // 3. Smart AI Fortification — Paranoid & wealthy AI kingdoms fortify borders
    for (var i = 0; i < kingdoms.length; i++) {
      final k = kingdoms[i];
      if (k.isPlayer) continue;
      final fortThreshold = k.personality == AiPersonality.paranoid ? 140 : 230;
      if (k.treasury >= fortThreshold && rng.chance(0.35)) {
        final upgradable = provinces
            .where((p) => p.ownerId == k.id && p.fortLevel < 4)
            .toList();
        if (upgradable.isNotEmpty) {
          final target = rng.pick(upgradable);
          final cost = target.fortLevel * 85;
          if (k.treasury >= cost) {
            kingdoms[i] = k.copyWith(treasury: k.treasury - cost);
            provinces = provinces
                .map(
                  (p) => p.id == target.id
                      ? p.copyWith(fortLevel: p.fortLevel + 1, unrest: p.unrest - 6)
                      : p,
                )
                .toList();
          }
        }
      }
    }

    // 4. Live AI vs AI Wars & Border Shifts (world changes dynamically around you!)
    final aiKingdoms = kingdoms.where((k) => !k.isPlayer).toList();
    if (aiKingdoms.length >= 2 && nextTurn >= 3 && rng.chance(0.20)) {
      final attackers = aiKingdoms
          .where((k) =>
              k.personality == AiPersonality.expansionist || k.manpower >= 1200)
          .toList();
      if (attackers.isNotEmpty) {
        final att = rng.pick(attackers);
        final targets = aiKingdoms.where((k) => k.id != att.id).toList();
        final def = rng.pick(targets);
        final defProvs = provinces.where((p) => p.ownerId == def.id).toList();
        if (defProvs.length >= 2) {
          final attRuler = state.rulers.firstWhere((r) => r.id == att.rulerId);
          final defRuler = state.rulers.firstWhere((r) => r.id == def.rulerId);
          final attPower = att.manpower + attRuler.war * 85;
          final defPower = def.manpower + defRuler.war * 85 + 220;
          if (rng.chance((attPower / (attPower + defPower)).clamp(0.25, 0.72))) {
            final seized = rng.pick(defProvs);
            provinces = provinces
                .map(
                  (p) => p.id == seized.id
                      ? p.copyWith(ownerId: att.id, unrest: 34)
                      : p,
                )
                .toList();
            kingdoms = kingdoms.map((k) {
              if (k.id == att.id) {
                return k.copyWith(
                  manpower: k.manpower - 160,
                  prestige: k.prestige + 18,
                );
              }
              if (k.id == def.id) {
                return k.copyWith(manpower: k.manpower - 210);
              }
              return k;
            }).toList();
            newChronicles.insert(
              0,
              ChronicleEvent(
                id: 'aivai_${nextTurn}_${seized.id}',
                turn: nextTurn,
                year: newYear,
                season: newSeason,
                title: '${att.name} Seizes ${seized.name}',
                summary:
                    'Riders report ${att.name} broke the defenses of ${def.name} and claimed ${seized.name}. The balance of power shifts.',
                tone: EventTone.diplomacy,
              ),
            );
          }
        }
      }
    }

    // 5. Player rebellion threshold check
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
              'High unrest (${targetProv.unrest}%) sparked a local uprising. Open Realm to grant Amnesty or execute traitors.',
          tone: EventTone.danger,
        ),
      );
      provinces = provinces
          .map(
            (p) => p.id == targetProv.id
                ? p.copyWith(
                    unrest: 45,
                    population: (p.population * 0.94).round(),
                  )
                : p,
          )
          .toList();
    }

    // 6. Remove expired treaties
    final treaties =
        state.treaties.where((t) => t.expiresTurn > nextTurn).toList();

    // 7. Active wars: smart AI counter-pushes every season for longer, tenser wars
    var wars = state.wars.map((w) {
      final enemyId =
          w.attackerId == state.playerKingdomId ? w.defenderId : w.attackerId;
      final enemy = kingdoms.firstWhere((k) => k.id == enemyId);
      final enemyRuler = state.rulers.firstWhere((r) => r.id == enemy.rulerId);
      final counterSwing =
          (enemyRuler.war >= 10 || enemy.manpower > playerK.manpower)
              ? rng.rangeInt(4, 11)
              : rng.rangeInt(1, 6);
      final signedCounter =
          w.attackerId == state.playerKingdomId ? -counterSwing : counterSwing;

      final updatedScore = w.warScore + signedCounter;
      final target = provinces.firstWhere((p) => p.id == w.targetProvinceId);
      final nextBattle = w.pendingBattleTitle ??
          (rng.chance(0.75) ? 'Counter-push at ${target.name}' : null);
      return w.copyWith(
        warScore: updatedScore,
        pendingBattleTitle: nextBattle,
      );
    }).toList();

    final remainingWars = <WarState>[];
    for (final w in wars) {
      if (w.warScore >= 100 || w.warScore <= -100) {
        final winnerId = w.warScore >= 100 ? w.attackerId : w.defenderId;
        final target = provinces.firstWhere((p) => p.id == w.targetProvinceId);
        provinces = provinces
            .map(
              (p) => p.id == target.id
                  ? p.copyWith(ownerId: winnerId, unrest: 28)
                  : p,
            )
            .toList();
        newChronicles.insert(
          0,
          ChronicleEvent(
            id: 'peace_${nextTurn}_${w.id}',
            turn: nextTurn,
            year: newYear,
            season: newSeason,
            title: winnerId == state.playerKingdomId
                ? 'Victory: ${target.name} Annexed!'
                : 'Defeat: ${target.name} Lost',
            summary: winnerId == state.playerKingdomId
                ? 'After a grueling campaign, your banners now fly over ${target.name}.'
                : 'Enemy forces outlasted your siege and seized ${target.name}.',
            tone: winnerId == state.playerKingdomId
                ? EventTone.triumph
                : EventTone.danger,
          ),
        );
      } else {
        remainingWars.add(w);
      }
    }
    wars = remainingWars;

    // 8. Smart AI opportunistic war declarations against player
    if (wars.isEmpty && nextTurn >= 4 && rng.chance(0.18)) {
      final aggressors = kingdoms
          .where((k) =>
              !k.isPlayer &&
              (k.relationToPlayer < 15 ||
                  k.personality == AiPersonality.expansionist))
          .toList();
      if (aggressors.isNotEmpty) {
        final enemy = rng.pick(aggressors);
        final protected = treaties.any(
          (t) =>
              t.involves(enemy.id) &&
              t.involves(state.playerKingdomId) &&
              (t.clauses.contains(TreatyClause.truce) ||
                  t.clauses.contains(TreatyClause.alliance)),
        );
        final playerProvs =
            provinces.where((p) => p.ownerId == state.playerKingdomId).toList();
        if (!protected && playerProvs.isNotEmpty) {
          final targetProv = rng.pick(playerProvs);
          wars.add(
            WarState(
              id: 'war_${nextTurn}_${enemy.id}',
              attackerId: enemy.id,
              defenderId: state.playerKingdomId,
              warScore: 0,
              targetProvinceId: targetProv.id,
              startedTurn: nextTurn,
              pendingBattleTitle: 'Frontier Clash at ${targetProv.name}',
            ),
          );
          newChronicles.insert(
            0,
            ChronicleEvent(
              id: 'decl_${nextTurn}_${enemy.id}',
              turn: nextTurn,
              year: newYear,
              season: newSeason,
              title: '${enemy.name} Declares War!',
              summary:
                  'Marching on ${targetProv.name}. Open Diplomacy to command the battle.',
              tone: EventTone.danger,
            ),
          );
        }
      }
    }

    // 9. Age ruler yearly (every 4 turns) & multi-generation succession
    var rulers = state.rulers;
    if (nextTurn % 4 == 0) {
      rulers = rulers
          .map(
            (r) => r.copyWith(
              age: r.age + 1,
              heirAge: r.heirAge != null ? r.heirAge! + 1 : null,
            ),
          )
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
        newChronicles.insert(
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

    // 10. Rich world flavor events every 3 seasons
    if (nextTurn % 3 == 0) {
      final flavor = rng.pick([
        (
          'Merchant Caravan Arrives',
          'Silk traders pay toll at your gates (+55 Gold).',
          EventTone.triumph,
          55,
          0,
        ),
        (
          'Bountiful Harvest',
          'Granaries brim before winter frost (+50 Grain).',
          EventTone.triumph,
          0,
          50,
        ),
        (
          'Bard Sings of Your Reign',
          'Travelers spread legends across foreign taverns (+12 Prestige).',
          EventTone.diplomacy,
          0,
          0,
        ),
        (
          'Smugglers Apprehended',
          'Border wardens seize contraband coin at dusk (+40 Gold).',
          EventTone.triumph,
          40,
          0,
        ),
      ]);
      newChronicles.insert(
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
            .map(
              (k) => k.isPlayer
                  ? k.copyWith(
                      treasury: k.treasury + flavor.$4,
                      grain: k.grain + flavor.$5,
                    )
                  : k,
            )
            .toList();
      }
    }

    return state.copyWith(
      turn: nextTurn,
      provinces: provinces,
      kingdoms: kingdoms,
      rulers: rulers,
      treaties: treaties,
      wars: wars,
      chronicles: newChronicles.take(60).toList(),
      legacy: newLegacy,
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
      if (owner.dread >= 50) (label: 'High Dread Deterrence', delta: -2),
      if (owner.grain <= 0) (label: 'Granary Famine', delta: 10),
    ];
  }
}
