import 'dart:math';

import '../../core/rng/seeded_rng.dart';
import '../models/chronicle_event.dart';
import '../models/game_state.dart';
import '../models/kingdom.dart';
import '../models/province.dart';
import '../models/treaty.dart';
import '../models/war.dart';
import 'ai_supreme_brain.dart';

/// Result returned after executing one full turn of the Supreme AI Brain.
class AiTurnStepResult {
  const AiTurnStepResult({
    required this.state,
    required this.memory,
    required this.decisions,
  });

  final GameState state;
  final AiMemoryBank memory;
  final List<AiDecision> decisions;
}

/// Deterministic executor bridging [AiSupremeBrain] into [GameState].
/// Every non-player kingdom reasons independently, remembers grudges, forms
/// anti-hegemon pacts, manages taxes/famine/forts, and wages calculated wars.
class AiSupremeSimulationBridge {
  const AiSupremeSimulationBridge._();

  static AiTurnStepResult runAllAiKingdoms(
    GameState state,
    AiMemoryBank memory,
  ) {
    final rng = SeededRng(state.seed + state.turn * 97 + 13);
    var currentMemory = memory.advanceTurnDecay(state);
    var kingdoms = List<Kingdom>.from(state.kingdoms);
    var provinces = List<Province>.from(state.provinces);
    var treaties = List<Treaty>.from(state.treaties);
    var wars = List<WarState>.from(state.wars);
    var chronicles = List<ChronicleEvent>.from(state.chronicles);
    final executed = <AiDecision>[];

    GameState snapshot() => state.copyWith(
          kingdoms: kingdoms,
          provinces: provinces,
          treaties: treaties,
          wars: wars,
          chronicles: chronicles,
        );

    void updateKingdom(Kingdom updated) {
      kingdoms = kingdoms.map((k) => k.id == updated.id ? updated : k).toList();
    }

    void updateProvince(Province updated) {
      provinces = provinces.map((p) => p.id == updated.id ? updated : p).toList();
    }

    void addWhisper(String id, String title, String summary, EventTone tone) {
      chronicles.insert(
        0,
        ChronicleEvent(
          id: id,
          turn: state.turn,
          year: state.year,
          season: state.season,
          title: title,
          summary: summary,
          tone: tone,
        ),
      );
    }

    final aiIds = kingdoms.where((k) => !k.isPlayer).map((k) => k.id).toList();
    for (final aiId in aiIds) {
      final k = kingdoms.firstWhere((e) => e.id == aiId);
      final liveState = snapshot();
      final decision = AiSupremeBrain.chooseBestAction(liveState, k, currentMemory);
      executed.add(decision);

      switch (decision.type) {
        case AiActionType.stockpileGrain:
          if (k.treasury >= 35) {
            updateKingdom(k.copyWith(
              treasury: k.treasury - 35,
              grain: k.grain + 65,
            ));
          } else {
            updateKingdom(k.copyWith(grain: k.grain + 25));
          }
          break;

        case AiActionType.lowerTaxes:
          updateKingdom(k.copyWith(taxLevel: TaxLevel.low));
          break;

        case AiActionType.raiseTaxes:
          updateKingdom(k.copyWith(taxLevel: TaxLevel.harsh));
          break;

        case AiActionType.balanceTaxes:
          updateKingdom(k.copyWith(taxLevel: TaxLevel.balanced));
          break;

        case AiActionType.stabilizeUnrest:
          final pid = decision.targetProvinceId;
          if (pid != null && k.treasury >= 40) {
            final idx = provinces.indexWhere((p) => p.id == pid);
            if (idx >= 0) {
              updateKingdom(k.copyWith(treasury: k.treasury - 40));
              updateProvince(
                provinces[idx].copyWith(unrest: max(10, provinces[idx].unrest - 22)),
              );
            }
          }
          break;

        case AiActionType.buildBorderFort:
          final pid = decision.targetProvinceId;
          if (pid != null && k.treasury >= 120) {
            final idx = provinces.indexWhere((p) => p.id == pid);
            if (idx >= 0 && provinces[idx].fortLevel < 4) {
              updateKingdom(k.copyWith(treasury: k.treasury - 120));
              updateProvince(
                provinces[idx].copyWith(fortLevel: provinces[idx].fortLevel + 1),
              );
              if (rng.chance(0.28) && decision.spyWhisper != null) {
                addWhisper(
                  'ai_fort_${state.turn}_$aiId',
                  'Frontier Fortifications',
                  decision.spyWhisper!,
                  EventTone.neutral,
                );
              }
            }
          }
          break;

        case AiActionType.declareWar:
        case AiActionType.exploitBackstab:
          final targetId = decision.targetKingdomId;
          final targetProvId = decision.targetProvinceId;
          if (targetId == null || targetProvId == null) break;
          final alreadyAtWar = wars.any((w) =>
              (w.attackerId == aiId && w.defenderId == targetId) ||
              (w.attackerId == targetId && w.defenderId == aiId));
          if (alreadyAtWar) break;

          final targetProv = provinces.firstWhere((p) => p.id == targetProvId);
          final targetK = kingdoms.firstWhere((e) => e.id == targetId);
          wars.add(WarState(
            id: 'aiwar_${state.turn}_${aiId}_$targetId',
            attackerId: aiId,
            defenderId: targetId,
            warScore: 0,
            targetProvinceId: targetProvId,
            startedTurn: state.turn,
            pendingBattleTitle: 'Frontier Clash at ${targetProv.name}',
          ));
          currentMemory = currentMemory.recordEvent(
            sourceId: targetId,
            targetId: aiId,
            grudgeDelta: decision.type == AiActionType.exploitBackstab ? 42 : 28,
            turn: state.turn,
            reason: decision.type == AiActionType.exploitBackstab
                ? 'Opportunistic backstab at ${targetProv.name}'
                : 'Declared war for ${targetProv.name}',
            targetExpansionDelta: 16,
          );
          if (targetK.isPlayer || rng.chance(0.45)) {
            addWhisper(
              'aidecl_${state.turn}_${aiId}_$targetId',
              targetK.isPlayer
                  ? '${k.name} Declares War!'
                  : '${k.name} Strikes ${targetK.name}',
              targetK.isPlayer
                  ? 'Riders breach ${targetProv.name}. The border burns.'
                  : (decision.spyWhisper ??
                      '${k.name} marched across ${targetProv.name} in a calculated bid for land.'),
              targetK.isPlayer ? EventTone.danger : EventTone.neutral,
            );
          }
          break;

        case AiActionType.proposePeace:
        case AiActionType.proposeWhitePeace:
          final otherId = decision.targetKingdomId;
          if (otherId == null) break;
          final warIdx = wars.indexWhere((w) =>
              (w.attackerId == aiId && w.defenderId == otherId) ||
              (w.attackerId == otherId && w.defenderId == aiId));
          if (warIdx < 0) break;
          final war = wars[warIdx];
          final aiIsAttacker = war.attackerId == aiId;
          final aiScore = aiIsAttacker ? war.warScore : -war.warScore;

          // If decisively losing, concede the contested province to stop ruin.
          if (decision.type == AiActionType.proposePeace && aiScore <= -45) {
            final tIdx = provinces.indexWhere((p) => p.id == war.targetProvinceId);
            if (tIdx >= 0 && provinces[tIdx].ownerId == aiId) {
              updateProvince(provinces[tIdx].copyWith(ownerId: otherId, unrest: 26));
            }
          }
          wars.removeAt(warIdx);
          treaties.add(Treaty(
            id: 'truce_${state.turn}_${aiId}_$otherId',
            kingdomA: aiId,
            kingdomB: otherId,
            clauses: const [TreatyClause.truce],
            expiresTurn: state.turn + 12,
          ));
          currentMemory = currentMemory.recordEvent(
            sourceId: aiId,
            targetId: otherId,
            grudgeDelta: -8,
            turn: state.turn,
            reason: 'Signed peace treaty',
          );
          if (otherId == state.playerKingdomId || rng.chance(0.25)) {
            addWhisper(
              'aipeace_${state.turn}_${aiId}_$otherId',
              'Truce Sealed',
              decision.spyWhisper ??
                  '${k.name} has signed a 12-season truce to rebuild its banners.',
              EventTone.diplomacy,
            );
          }
          break;

        case AiActionType.formCoalition:
        case AiActionType.proposeDefensivePact:
          final allyId = decision.targetKingdomId;
          if (allyId == null) break;
          final exists = treaties.any((t) =>
              t.involves(aiId) &&
              t.involves(allyId) &&
              t.clauses.contains(TreatyClause.defensivePact));
          if (!exists) {
            treaties.add(Treaty(
              id: 'pact_${state.turn}_${aiId}_$allyId',
              kingdomA: aiId,
              kingdomB: allyId,
              clauses: const [TreatyClause.defensivePact],
              expiresTurn: state.turn + 16,
            ));
            currentMemory = currentMemory.recordEvent(
              sourceId: aiId,
              targetId: allyId,
              grudgeDelta: -12,
              turn: state.turn,
              reason: 'Forged defensive pact',
            );
            if (rng.chance(0.32) && decision.spyWhisper != null) {
              addWhisper(
                'aipact_${state.turn}_${aiId}_$allyId',
                'Court Whispers',
                decision.spyWhisper!,
                EventTone.diplomacy,
              );
            }
          }
          break;

        case AiActionType.proposeTrade:
          final partnerId = decision.targetKingdomId;
          if (partnerId == null) break;
          final exists = treaties.any((t) =>
              t.involves(aiId) &&
              t.involves(partnerId) &&
              t.clauses.contains(TreatyClause.tradeAgreement));
          if (!exists) {
            treaties.add(Treaty(
              id: 'trade_${state.turn}_${aiId}_$partnerId',
              kingdomA: aiId,
              kingdomB: partnerId,
              clauses: const [TreatyClause.tradeAgreement],
              expiresTurn: state.turn + 14,
            ));
          }
          break;

        case AiActionType.conductEspionage:
          final targetId = decision.targetKingdomId;
          if (targetId == null || k.treasury < 30) break;
          updateKingdom(k.copyWith(treasury: k.treasury - 30));
          final targetProvs = provinces.where((p) => p.ownerId == targetId).toList();
          if (targetProvs.isNotEmpty) {
            final targetProv = rng.pick(targetProvs);
            if (rng.chance(0.55)) {
              updateProvince(targetProv.copyWith(unrest: targetProv.unrest + 8));
              currentMemory = currentMemory.recordEvent(
                sourceId: targetId,
                targetId: aiId,
                grudgeDelta: 12,
                turn: state.turn,
                reason: 'Suspected covert agitation in ${targetProv.name}',
                sourceSpyAlertDelta: 22,
              );
            }
          }
          if (targetId == state.playerKingdomId && rng.chance(0.38)) {
            addWhisper(
              'aispy_${state.turn}_$aiId',
              'Shadow in the Keep',
              decision.spyWhisper ?? 'Rumors whisper of foreign gold stirring unrest along your roads.',
              EventTone.danger,
            );
          }
          break;

        case AiActionType.counterEspionage:
          if (k.treasury >= 25) {
            updateKingdom(k.copyWith(treasury: k.treasury - 25));
            currentMemory = currentMemory.recordEvent(
              sourceId: aiId,
              targetId: aiId,
              grudgeDelta: 0,
              turn: state.turn,
              reason: 'Counter-espionage sweep',
              sourceSpyAlertDelta: -30,
            );
          }
          break;

        case AiActionType.proposeAlliance:
        case AiActionType.offerTribute:
        case AiActionType.holdDefensiveLine:
        case AiActionType.prepareSuccession:
        case AiActionType.consolidateRealm:
          updateKingdom(k.copyWith(manpower: k.manpower + 18));
          break;
      }
    }

    return AiTurnStepResult(
      state: snapshot().copyWith(chronicles: chronicles.take(60).toList()),
      memory: currentMemory,
      decisions: executed,
    );
  }
}
