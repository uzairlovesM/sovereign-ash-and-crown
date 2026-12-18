import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/persistence/sovereign_database.dart';
import '../../core/rng/seeded_rng.dart';
import '../../domain/engine/battle_resolver.dart';
import '../../domain/engine/map_generator.dart';
import '../../domain/engine/simulation_engine.dart';
import '../../domain/engine/treaty_scorer.dart';
import '../../domain/engine/v2_systems.dart';
import '../../domain/engine/v5_grand_expansion.dart';
import '../../domain/models/chronicle_event.dart';
import '../../domain/models/game_state.dart';
import '../../domain/models/kingdom.dart';
import '../../domain/models/province.dart';
import '../../domain/models/treaty.dart';
import '../../domain/models/war.dart';

final darkModeProvider = StateProvider<bool>((ref) => true);

final gameControllerProvider = NotifierProvider<GameController, GameState>(
  GameController.new,
);

class GameController extends Notifier<GameState> {
  @override
  GameState build() {
    final initial = MapGenerator.generateWorld(114207);
    unawaited(_tryRestore());
    return initial;
  }

  Future<void> _tryRestore() async {
    try {
      final saved = await SovereignDatabase.instance.loadGame();
      if (saved != null) {
        state = saved;
      }
    } catch (_) {
      // Fresh generated world stays active on storage errors (e.g. tests/web).
    }
  }

  Future<void> _persist(GameState next) async {
    state = next;
    try {
      await SovereignDatabase.instance.saveGame(next);
    } catch (_) {
      // Safe no-op in headless/test environments.
    }
  }

  Future<bool> saveToSlot(String slotId) async {
    try {
      await SovereignDatabase.instance.saveGame(state, slotId: slotId);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> loadFromSlot(String slotId) async {
    try {
      final loaded = await SovereignDatabase.instance.loadGame(slotId: slotId);
      if (loaded != null) {
        state = loaded;
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  bool importFromJson(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final restored = GameState.fromJson(decoded);
      unawaited(_persist(restored));
      return true;
    } catch (_) {
      return false;
    }
  }

  bool hireMercenary(MercenaryCompany company) {
    final player = state.playerKingdom;
    if (player.treasury < company.cost) return false;
    final kingdoms = state.kingdoms
        .map(
          (k) => k.isPlayer
              ? k.copyWith(
                  treasury: k.treasury - company.cost,
                  manpower: k.manpower + company.manpowerBoost,
                )
              : k,
        )
        .toList();
    final event = ChronicleEvent(
      id: 'merc_${state.turn}_${company.id}',
      turn: state.turn,
      year: state.year,
      season: state.season,
      title: '${company.name} Hired',
      summary:
          '${company.manpowerBoost} seasoned mercenaries marched from ${company.origin} (-${company.cost}g).',
      tone: EventTone.triumph,
    );
    unawaited(
      _persist(
        state.copyWith(
          kingdoms: kingdoms,
          chronicles: [event, ...state.chronicles].take(60).toList(),
        ),
      ),
    );
    return true;
  }

  bool buildMonument(GreatMonument monument) {
    final player = state.playerKingdom;
    if (player.treasury < monument.goldCost) return false;
    final kingdoms = state.kingdoms
        .map(
          (k) => k.isPlayer
              ? k.copyWith(
                  treasury: k.treasury - monument.goldCost,
                  prestige: k.prestige + 45,
                )
              : k,
        )
        .toList();
    final provinces = state.provinces
        .map(
          (p) => p.ownerId == player.id ? p.copyWith(unrest: p.unrest - 6) : p,
        )
        .toList();
    final event = ChronicleEvent(
      id: 'mon_${state.turn}_${monument.id}',
      turn: state.turn,
      year: state.year,
      season: state.season,
      title: 'Wonder Raised: ${monument.name}',
      summary: '${monument.bonus} (+45 Prestige, -6 unrest).',
      tone: EventTone.triumph,
    );
    unawaited(
      _persist(
        state.copyWith(
          kingdoms: kingdoms,
          provinces: provinces,
          chronicles: [event, ...state.chronicles].take(60).toList(),
        ),
      ),
    );
    return true;
  }

  bool enactLaw(RoyalLaw law) {
    final player = state.playerKingdom;
    if (player.prestige < law.prestigeCost) return false;
    final kingdoms = state.kingdoms
        .map(
          (k) => k.isPlayer
              ? k.copyWith(prestige: k.prestige - law.prestigeCost)
              : k,
        )
        .toList();
    final event = ChronicleEvent(
      id: 'law_${state.turn}_${law.id}',
      turn: state.turn,
      year: state.year,
      season: state.season,
      title: 'Law Enacted: ${law.title}',
      summary: '[${law.branch}] ${law.effect}.',
      tone: EventTone.diplomacy,
    );
    unawaited(
      _persist(
        state.copyWith(
          kingdoms: kingdoms,
          chronicles: [event, ...state.chronicles].take(60).toList(),
        ),
      ),
    );
    return true;
  }

  int powerScoreFor(String kingdomId) {
    final k = state.kingdoms.firstWhere((e) => e.id == kingdomId);
    final provs = state.provincesOwnedBy(kingdomId).length;
    return provs * 120 + (k.treasury ~/ 8) + (k.manpower ~/ 40) + k.prestige;
  }

  void selectProvince(int? provinceId) {
    state = provinceId == null
        ? state.copyWith(clearSelection: true)
        : state.copyWith(selectedProvinceId: provinceId);
  }

  void newWorld([int? customSeed]) {
    final seed = customSeed ?? DateTime.now().millisecondsSinceEpoch % 999999;
    unawaited(_persist(MapGenerator.generateWorld(seed)));
  }

  void endTurn() {
    unawaited(_persist(SimulationEngine.advanceTurn(state)));
  }

  void setTaxLevel(TaxLevel level) {
    final kingdoms = state.kingdoms
        .map((k) => k.isPlayer ? k.copyWith(taxLevel: level) : k)
        .toList();
    unawaited(_persist(state.copyWith(kingdoms: kingdoms)));
  }

  void applyStoryChoice(String cardTitle, StoryChoice choice) {
    final kingdoms = state.kingdoms
        .map(
          (k) => k.isPlayer
              ? k.copyWith(
                  treasury: (k.treasury + choice.goldDelta).clamp(0, 999999),
                  prestige: (k.prestige + choice.prestigeDelta).clamp(0, 999999),
                  dread: k.dread + choice.dreadDelta,
                )
              : k,
        )
        .toList();
    final provinces = state.provinces
        .map(
          (p) => p.ownerId == state.playerKingdomId
              ? p.copyWith(unrest: p.unrest + choice.unrestDelta)
              : p,
        )
        .toList();
    final event = ChronicleEvent(
      id: 'st_${state.turn}_${DateTime.now().microsecondsSinceEpoch}',
      turn: state.turn,
      year: state.year,
      season: state.season,
      title: '$cardTitle: ${choice.label}',
      summary: choice.hint,
      tone: choice.prestigeDelta >= 0 ? EventTone.diplomacy : EventTone.danger,
    );
    unawaited(
      _persist(
        state.copyWith(
          kingdoms: kingdoms,
          provinces: provinces,
          chronicles: [event, ...state.chronicles].take(60).toList(),
        ),
      ),
    );
  }

  void punishRebels({required bool pardon}) {
    final kingdoms = state.kingdoms.map((k) {
      if (k.isPlayer) {
        return k.copyWith(
          dread: pardon ? k.dread - 8 : k.dread + 18,
          prestige: pardon ? k.prestige + 10 : k.prestige + 6,
        );
      }
      return k.copyWith(
        relationToPlayer:
            pardon ? k.relationToPlayer + 6 : k.relationToPlayer - 8,
      );
    }).toList();
    final provinces = state.provinces
        .map(
          (p) => p.ownerId == state.playerKingdomId
              ? p.copyWith(unrest: p.unrest + (pardon ? -14 : -8))
              : p,
        )
        .toList();
    final event = ChronicleEvent(
      id: 'reb_${state.turn}_${DateTime.now().microsecondsSinceEpoch}',
      turn: state.turn,
      year: state.year,
      season: state.season,
      title: pardon ? 'Royal Amnesty Granted' : 'Traitors Executed at Dawn',
      summary: pardon
          ? 'Unrest drops sharply (-14) and neighboring realms praise your mercy (+6 relations).'
          : 'Iron rule instills fear (+18 Dread, -8 unrest) but angers foreign courts (-8 relations).',
      tone: pardon ? EventTone.diplomacy : EventTone.danger,
    );
    unawaited(
      _persist(
        state.copyWith(
          kingdoms: kingdoms,
          provinces: provinces,
          chronicles: [event, ...state.chronicles].take(60).toList(),
        ),
      ),
    );
  }

  String executeEspionage(String targetKingdomId, EspionageOp op) {
    final player = state.playerKingdom;
    if (player.treasury < op.cost) {
      return 'Not enough gold (need ${op.cost}g).';
    }
    final target = state.kingdoms.firstWhere((k) => k.id == targetKingdomId);
    final rng = SeededRng(
      state.seed + state.turn * 53 + targetKingdomId.hashCode + op.id.hashCode,
    );
    final chance = (op.baseSuccessChance + state.playerRuler.intrigue * 0.02)
        .clamp(0.25, 0.95);
    final success = rng.chance(chance);

    var kingdoms = state.kingdoms
        .map((k) => k.isPlayer ? k.copyWith(treasury: k.treasury - op.cost) : k)
        .toList();
    var provinces = state.provinces;
    String msg;

    if (success) {
      if (op.id == 'siphon_gold') {
        kingdoms = kingdoms
            .map((k) => k.isPlayer ? k.copyWith(treasury: k.treasury + 95) : k)
            .toList();
        msg = 'Success! Agents siphoned 95 gold from ${target.name}.';
      } else if (op.id == 'incite_unrest') {
        provinces = provinces
            .map(
              (p) => p.ownerId == targetKingdomId
                  ? p.copyWith(unrest: p.unrest + 18)
                  : p,
            )
            .toList();
        msg = 'Success! Unrest ignited across ${target.name} (+18 unrest).';
      } else {
        kingdoms = kingdoms
            .map((k) => k.isPlayer ? k.copyWith(prestige: k.prestige + 25) : k)
            .toList();
        msg = 'Success! Forged claim recognized (+25 Prestige).';
      }
    } else {
      kingdoms = kingdoms
          .map(
            (k) => k.id == targetKingdomId
                ? k.copyWith(relationToPlayer: k.relationToPlayer - 15)
                : k,
          )
          .toList();
      msg = 'Failed! Agents were exposed in ${target.name} (-15 relations).';
    }

    final event = ChronicleEvent(
      id: 'spy_${state.turn}_${DateTime.now().microsecondsSinceEpoch}',
      turn: state.turn,
      year: state.year,
      season: state.season,
      title: 'Espionage: ${op.title}',
      summary: msg,
      tone: success ? EventTone.triumph : EventTone.danger,
    );
    unawaited(
      _persist(
        state.copyWith(
          kingdoms: kingdoms,
          provinces: provinces,
          chronicles: [event, ...state.chronicles].take(60).toList(),
        ),
      ),
    );
    return msg;
  }

  bool upgradeFort(int provinceId) {
    final player = state.playerKingdom;
    final idx = state.provinces.indexWhere((p) => p.id == provinceId);
    if (idx == -1) return false;
    final prov = state.provinces[idx];
    if (prov.ownerId != player.id || prov.fortLevel >= 4) return false;
    final cost = prov.fortLevel * 85;
    if (player.treasury < cost) return false;

    final kingdoms = state.kingdoms
        .map((k) => k.isPlayer ? k.copyWith(treasury: k.treasury - cost) : k)
        .toList();
    final provinces = List<Province>.of(state.provinces);
    provinces[idx] = prov.copyWith(
      fortLevel: prov.fortLevel + 1,
      unrest: prov.unrest - 8,
    );
    unawaited(
      _persist(state.copyWith(kingdoms: kingdoms, provinces: provinces)),
    );
    return true;
  }

  bool holdRoyalFeast() {
    final player = state.playerKingdom;
    if (player.treasury < 70) return false;
    final kingdoms = state.kingdoms
        .map(
          (k) => k.isPlayer
              ? k.copyWith(treasury: k.treasury - 70, prestige: k.prestige + 15)
              : k.copyWith(relationToPlayer: k.relationToPlayer + 4),
        )
        .toList();
    final provinces = state.provinces
        .map(
          (p) => p.ownerId == player.id ? p.copyWith(unrest: p.unrest - 12) : p,
        )
        .toList();
    final chronicle = ChronicleEvent(
      id: 'feast_${state.turn}_${DateTime.now().microsecondsSinceEpoch}',
      turn: state.turn,
      year: state.year,
      season: state.season,
      title: 'Grand Royal Banquet',
      summary:
          'Nobles and commoners celebrate across the realm. Unrest drops (-12) and relations warm (+4).',
      tone: EventTone.diplomacy,
    );
    unawaited(
      _persist(
        state.copyWith(
          kingdoms: kingdoms,
          provinces: provinces,
          chronicles: [chronicle, ...state.chronicles].take(60).toList(),
        ),
      ),
    );
    return true;
  }

  TreatyScoreResult previewTreaty(
    String targetKingdomId,
    List<TreatyClause> clauses,
  ) {
    final target = state.kingdoms.firstWhere((k) => k.id == targetKingdomId);
    final atWar = state.wars.any(
      (w) =>
          (w.attackerId == state.playerKingdomId &&
              w.defenderId == targetKingdomId) ||
          (w.defenderId == state.playerKingdomId &&
              w.attackerId == targetKingdomId),
    );
    return TreatyScorer.evaluate(
      player: state.playerKingdom,
      playerRuler: state.playerRuler,
      target: target,
      clauses: clauses,
      alreadyAtWar: atWar,
    );
  }

  bool proposeTreaty(String targetKingdomId, List<TreatyClause> clauses) {
    if (clauses.isEmpty) return false;
    final score = previewTreaty(targetKingdomId, clauses);
    if (!score.willAccept) return false;

    final hasTribute = clauses.contains(TreatyClause.tributeOffered);
    if (hasTribute && state.playerKingdom.treasury < 120) return false;

    final treaty = Treaty(
      id: 'tr_${state.turn}_$targetKingdomId',
      kingdomA: state.playerKingdomId,
      kingdomB: targetKingdomId,
      clauses: clauses,
      expiresTurn: state.turn + 12,
    );

    final kingdoms = state.kingdoms.map((k) {
      if (k.isPlayer && hasTribute) {
        return k.copyWith(treasury: k.treasury - 120, prestige: k.prestige + 10);
      }
      if (k.id == targetKingdomId) {
        return k.copyWith(
          relationToPlayer: k.relationToPlayer + (hasTribute ? 18 : 8),
        );
      }
      return k;
    }).toList();

    final target = state.kingdoms.firstWhere((k) => k.id == targetKingdomId);
    final event = ChronicleEvent(
      id: 'tr_ev_${state.turn}_${DateTime.now().microsecondsSinceEpoch}',
      turn: state.turn,
      year: state.year,
      season: state.season,
      title: 'Treaty Sealed with ${target.name}',
      summary: 'Agreed clauses: ${clauses.map((c) => c.label).join(', ')}.',
      tone: EventTone.diplomacy,
    );

    unawaited(
      _persist(
        state.copyWith(
          kingdoms: kingdoms,
          treaties: [...state.treaties, treaty],
          chronicles: [event, ...state.chronicles].take(60).toList(),
        ),
      ),
    );
    return true;
  }

  void declareWar(String targetKingdomId) {
    final targetProvs = state.provincesOwnedBy(targetKingdomId);
    if (targetProvs.isEmpty) return;
    final alreadyAtWar = state.wars.any(
      (w) =>
          (w.attackerId == state.playerKingdomId &&
              w.defenderId == targetKingdomId) ||
          (w.defenderId == state.playerKingdomId &&
              w.attackerId == targetKingdomId),
    );
    if (alreadyAtWar) return;

    final target = state.kingdoms.firstWhere((k) => k.id == targetKingdomId);
    final targetProv = targetProvs.first;
    final war = WarState(
      id: 'war_${state.turn}_$targetKingdomId',
      attackerId: state.playerKingdomId,
      defenderId: targetKingdomId,
      warScore: 0,
      targetProvinceId: targetProv.id,
      startedTurn: state.turn,
      pendingBattleTitle: 'Siege of ${targetProv.name}',
    );
    final kingdoms = state.kingdoms
        .map(
          (k) => k.id == targetKingdomId
              ? k.copyWith(relationToPlayer: k.relationToPlayer - 45)
              : k,
        )
        .toList();
    final event = ChronicleEvent(
      id: 'war_ev_${state.turn}_${DateTime.now().microsecondsSinceEpoch}',
      turn: state.turn,
      year: state.year,
      season: state.season,
      title: 'War Declared on ${target.name}',
      summary:
          'Your host marches on ${targetProv.name}. Open Diplomacy to command the battle.',
      tone: EventTone.danger,
    );
    unawaited(
      _persist(
        state.copyWith(
          kingdoms: kingdoms,
          wars: [...state.wars, war],
          chronicles: [event, ...state.chronicles].take(60).toList(),
        ),
      ),
    );
  }

  BattleResolution resolveBattleChoice(String warId, BattleOption option) {
    final war = state.wars.firstWhere((w) => w.id == warId);
    final result = BattleResolver.resolve(
      option: option,
      playerRuler: state.playerRuler,
      seed: state.seed + state.turn * 97 + warId.hashCode,
    );
    final playerIsAttacker = war.attackerId == state.playerKingdomId;
    final signedDelta =
        playerIsAttacker ? result.scoreDelta : -result.scoreDelta;

    final wars = state.wars
        .map(
          (w) => w.id == warId
              ? w.copyWith(warScore: w.warScore + signedDelta, clearBattle: true)
              : w,
        )
        .toList();
    final kingdoms = state.kingdoms
        .map(
          (k) => k.isPlayer
              ? k.copyWith(manpower: k.manpower - result.manpowerLoss)
              : k,
        )
        .toList();
    final event = ChronicleEvent(
      id: 'bat_${state.turn}_${DateTime.now().microsecondsSinceEpoch}',
      turn: state.turn,
      year: state.year,
      season: state.season,
      title: result.succeeded ? 'Battlefield Triumph' : 'Battlefield Setback',
      summary:
          '${result.narrative} (${result.scoreDelta >= 0 ? '+' : ''}${result.scoreDelta} War Score, -${result.manpowerLoss} manpower).',
      tone: result.succeeded ? EventTone.triumph : EventTone.danger,
    );
    unawaited(
      _persist(
        state.copyWith(
          wars: wars,
          kingdoms: kingdoms,
          chronicles: [event, ...state.chronicles].take(60).toList(),
        ),
      ),
    );
    return result;
  }
}
