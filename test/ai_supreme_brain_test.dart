import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_ash_and_crown/domain/engine/ai_supreme_brain.dart';
import 'package:sovereign_ash_and_crown/domain/engine/ai_supreme_simulation_bridge.dart';
import 'package:sovereign_ash_and_crown/domain/models/game_state.dart';
import 'package:sovereign_ash_and_crown/domain/models/kingdom.dart';
import 'package:sovereign_ash_and_crown/domain/models/province.dart';
import 'package:sovereign_ash_and_crown/domain/models/ruler.dart';
import 'package:sovereign_ash_and_crown/domain/models/treaty.dart';
import 'package:sovereign_ash_and_crown/domain/models/war.dart';

GameState _buildFixture({
  int turn = 10,
  int aiGrain = 200,
  int aiTreasury = 400,
  int aiManpower = 1200,
  int aiUnrest = 20,
  TaxLevel aiTax = TaxLevel.balanced,
  AiPersonality aiPersonality = AiPersonality.expansionist,
  List<Treaty> treaties = const [],
  List<WarState> wars = const [],
  bool playerHegemon = false,
}) {
  final provs = <Province>[
    Province(
      id: 1,
      name: 'Ashkeep',
      center: const Offset(100, 100),
      polygon: const [Offset(0, 0), Offset(100, 0), Offset(100, 100)],
      neighborIds: const [2],
      biome: Biome.plains,
      ownerId: 'ai1',
      population: 1200,
      goldYield: 40,
      grainYield: 25,
      unrest: aiUnrest,
      fortLevel: 1,
      isCapital: true,
    ),
    Province(
      id: 2,
      name: 'Ironvale',
      center: const Offset(200, 100),
      polygon: const [Offset(100, 0), Offset(200, 0), Offset(200, 100)],
      neighborIds: const [1, 3],
      biome: Biome.plains,
      ownerId: 'player',
      population: 900,
      goldYield: 35,
      grainYield: 20,
      unrest: 15,
      fortLevel: 1,
    ),
    Province(
      id: 3,
      name: 'Goldreach',
      center: const Offset(300, 100),
      polygon: const [Offset(200, 0), Offset(300, 0), Offset(300, 100)],
      neighborIds: const [2],
      biome: Biome.highland,
      ownerId: playerHegemon ? 'player' : 'ai2',
      population: 1000,
      goldYield: 38,
      grainYield: 18,
      unrest: 12,
      fortLevel: 2,
    ),
  ];

  final kingdoms = <Kingdom>[
    Kingdom(
      id: 'ai1',
      name: 'Vaelor',
      colorValue: 0xFF8B2E2E,
      crestSeed: 1,
      rulerId: 'r_ai1',
      treasury: aiTreasury,
      grain: aiGrain,
      manpower: aiManpower,
      prestige: 100,
      dread: 10,
      personality: aiPersonality,
      relationToPlayer: -20,
      taxLevel: aiTax,
    ),
    const Kingdom(
      id: 'player',
      name: 'Aurelia',
      colorValue: 0xFFC59B38,
      crestSeed: 2,
      rulerId: 'r_player',
      treasury: 180,
      grain: 150,
      manpower: 450,
      prestige: 120,
      dread: 5,
      personality: AiPersonality.honorable,
      relationToPlayer: 0,
      taxLevel: TaxLevel.balanced,
      isPlayer: true,
    ),
    const Kingdom(
      id: 'ai2',
      name: 'Drakmoor',
      colorValue: 0xFF2E5E8B,
      crestSeed: 3,
      rulerId: 'r_ai2',
      treasury: 220,
      grain: 140,
      manpower: 600,
      prestige: 90,
      dread: 15,
      personality: AiPersonality.paranoid,
      relationToPlayer: -10,
      taxLevel: TaxLevel.balanced,
    ),
  ];

  const rulers = <Ruler>[
    Ruler(
      id: 'r_ai1',
      name: 'Kael',
      dynastyName: 'Vael',
      dynastyMotto: 'Iron First',
      age: 34,
      economy: 9,
      war: 13,
      intrigue: 10,
      learning: 8,
      diplomacy: 7,
      traits: ['Bold'],
      heirName: 'Soren',
      heirAge: 18,
    ),
    Ruler(
      id: 'r_player',
      name: 'Aldric',
      dynastyName: 'Aurelia',
      dynastyMotto: 'Light Endures',
      age: 30,
      economy: 10,
      war: 9,
      intrigue: 8,
      learning: 10,
      diplomacy: 10,
      traits: ['Just'],
      heirName: 'Rowan',
      heirAge: 18,
    ),
    Ruler(
      id: 'r_ai2',
      name: 'Maren',
      dynastyName: 'Drak',
      dynastyMotto: 'Stone Watches',
      age: 38,
      economy: 10,
      war: 8,
      intrigue: 12,
      learning: 9,
      diplomacy: 8,
      traits: ['Cautious'],
      heirName: 'Talia',
      heirAge: 19,
    ),
  ];

  return GameState(
    seed: 42,
    turn: turn,
    playerKingdomId: 'player',
    provinces: provs,
    kingdoms: kingdoms,
    rulers: rulers,
    treaties: treaties,
    wars: wars,
    chronicles: const [],
    legacy: const [],
  );
}

void main() {
  test('AI prioritizes grain stockpile during famine risk over war', () {
    final state = _buildFixture(aiGrain: 5, aiManpower: 2000, turn: 11);
    final ai1 = state.kingdoms.first;
    final best = AiSupremeBrain.chooseBestAction(state, ai1, const AiMemoryBank());
    expect(best.type, AiActionType.stockpileGrain);
  });

  test('AI refuses to open suicidal second front when already at war', () {
    final state = _buildFixture(
      wars: const [
        WarState(
          id: 'w1',
          attackerId: 'ai1',
          defenderId: 'ai2',
          warScore: 5,
          targetProvinceId: 3,
          startedTurn: 8,
        ),
      ],
    );
    final ai1 = state.kingdoms.first;
    final decisions = AiSupremeBrain.evaluateDecisions(state, ai1, const AiMemoryBank());
    expect(
      decisions.any((d) => d.type == AiActionType.declareWar || d.type == AiActionType.exploitBackstab),
      isFalse,
    );
  });

  test('AI respects active truce and does not declare war', () {
    final state = _buildFixture(
      treaties: const [
        Treaty(
          id: 't1',
          kingdomA: 'ai1',
          kingdomB: 'player',
          clauses: [TreatyClause.truce],
          expiresTurn: 20,
        ),
      ],
    );
    final ai1 = state.kingdoms.first;
    final decisions = AiSupremeBrain.evaluateDecisions(state, ai1, const AiMemoryBank());
    expect(
      decisions.any((d) => d.targetKingdomId == 'player' && d.type == AiActionType.declareWar),
      isFalse,
    );
  });

  test('AI grudge memory persists and decays over turns', () {
    final mem = const AiMemoryBank().recordEvent(
      sourceId: 'ai1',
      targetId: 'player',
      grudgeDelta: 30,
      turn: 10,
      reason: 'Broken oath',
    );
    expect(mem.grudgeScore('ai1', 'player', 10), 30);
    expect(mem.grudgeScore('ai1', 'player', 22), 28);
  });

  test('AI lowers harsh taxes when unrest crosses crisis threshold', () {
    final state = _buildFixture(aiUnrest: 60, aiTax: TaxLevel.harsh);
    final ai1 = state.kingdoms.first;
    final decisions = AiSupremeBrain.evaluateDecisions(state, ai1, const AiMemoryBank());
    expect(decisions.any((d) => d.type == AiActionType.lowerTaxes), isTrue);
  });

  test('Bridge executes full AI turn deterministically without crashes', () {
    final state = _buildFixture(aiManpower: 2200, aiGrain: 250, aiTreasury: 500);
    final result = AiSupremeSimulationBridge.runAllAiKingdoms(state, const AiMemoryBank());
    expect(result.decisions.length, 2);
    expect(result.state.kingdoms.length, 3);
  });
}
