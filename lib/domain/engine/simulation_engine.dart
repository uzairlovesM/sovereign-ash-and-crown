import '../../core/rng/seeded_rng.dart';
import '../models/chronicle_event.dart';
import '../models/game_state.dart';
import '../models/kingdom.dart';
import '../models/province.dart';
import '../models/ruler.dart';
import '../models/treaty.dart';
import '../models/war.dart';

/// Pure deterministic turn simulator: seasonal modifiers, economy, unrest
/// factors, rebellions, AI war/peace pressure, dynasty aging & succession,
/// and dynamic world events.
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

    // 1. Update kingdom resources with seasonal curves
    var kingdoms = state.kingdoms.map((k) {
      final goldDelta = (state.goldIncomeFor(k.id) * seasonGoldMult).round();
      final grainDelta = (state.grainIncomeFor(k.id) * seasonGrainMult).round() -
          state.provincesOwnedBy(k.id).length * 8;
      final manpowerGain = state.provincesOwnedBy(k.id).length * 55;
      return k.copyWith(
        treasury: (k.treasury + goldDelta).clamp(0, 999999),
        grain: (k.grain + grainDelta).clamp(0, 999999),
        manpower: k.manpower + manpowerGain,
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
        return p.copyWith(unrest: p.unrest + rng.rangeInt(-2, 2));
      }
      final fortRelief = -p.fortLevel;
      final delta =
          taxUnrest + faminePenalty + fortRelief + dreadRelief + rng.rangeInt(-1, 2);
      return p.copyWith(unrest: p.unrest + delta);
    }).toList();

    // 3. Check rebellion threshold (clearly reported with remedy cue)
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
              'High unrest (${targetProv.unrest}%) sparked a local uprising. Use Realm decrees (Pardon/Execute), lower taxes, or upgrade forts.',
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

    // 4. Remove expired treaties
    final treaties =
        state.treaties.where((t) => t.expiresTurn > nextTurn).toList();

    // 5. Progress active wars & generate battle prompts
    var wars = state.wars.map((w) {
      if (w.pendingBattleTitle == null && rng.chance(0.65)) {
        final target = provinces.firstWhere((p) => p.id == w.targetProvinceId);
        return w.copyWith(pendingBattleTitle: 'Skirmish at ${target.name}');
      }
      return w;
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
                ? 'Your banners now fly over ${target.name}. Peace returns across the border.'
                : 'Enemy forces forced concessions and seized ${target.name}.',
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

    // 6. Occasional AI expansionist war check (respects truces & alliances)
    if (wars.isEmpty && nextTurn >= 4 && rng.chance(0.16)) {
      final enemy = rng.pick(kingdoms.where((k) => !k.isPlayer).toList());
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
                'Marching on ${targetProv.name}. Open Diplomacy to choose your battle tactic.',
            tone: EventTone.danger,
          ),
        );
      }
    }

    // 7. Age ruler yearly (every 4 turns) & handle succession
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

    // 8. Rich dynamic world events every 3 seasons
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
          'Travelers spread legends of House Valen across foreign taverns (+12 Prestige).',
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
