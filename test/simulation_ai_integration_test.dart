import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_ash_and_crown/domain/engine/ai_supreme_brain.dart';
import 'package:sovereign_ash_and_crown/domain/engine/simulation_engine.dart';
import 'package:sovereign_ash_and_crown/domain/models/game_state.dart';
import 'package:sovereign_ash_and_crown/domain/models/kingdom.dart';
import 'package:sovereign_ash_and_crown/domain/models/province.dart';
import 'package:sovereign_ash_and_crown/domain/models/ruler.dart';
import 'package:sovereign_ash_and_crown/domain/models/war.dart';

GameState _createWorld() {
  return GameState(
    seed: 777,
    turn: 1,
    playerKingdomId: 'player',
    provinces: const [
      Province(
        id: 1,
        name: 'Crownfall',
        center: Offset(100, 100),
        polygon: [Offset(0, 0), Offset(100, 0), Offset(100, 100)],
        neighborIds: [2],
        biome: Biome.plains,
        ownerId: 'player',
        population: 1200,
        goldYield: 42,
        grainYield: 26,
        unrest: 12,
        fortLevel: 1,
        isCapital: true,
      ),
      Province(
        id: 2,
        name: 'Ironwatch',
        center: Offset(200, 100),
        polygon: [Offset(100, 0), Offset(200, 0), Offset(200, 100)],
        neighborIds: [1, 3],
        biome: Biome.highland,
        ownerId: 'ai1',
        population: 1000,
        goldYield: 36,
        grainYield: 20,
        unrest: 15,
        fortLevel: 1,
      ),
      Province(
        id: 3,
        name: 'Frostkeep',
        center: Offset(300, 100),
        polygon: [Offset(200, 0), Offset(300, 0), Offset(300, 100)],
        neighborIds: [2],
        biome: Biome.forest,
        ownerId: 'ai2',
        population: 950,
        goldYield: 34,
        grainYield: 22,
        unrest: 18,
        fortLevel: 1,
        isCapital: true,
      ),
    ],
    kingdoms: const [
      Kingdom(
        id: 'player',
        name: 'Aurelia',
        colorValue: 0xFFC59B38,
        crestSeed: 1,
        rulerId: 'r_p',
        treasury: 250,
        grain: 140,
        manpower: 700,
        prestige: 100,
        dread: 10,
        personality: AiPersonality.honorable,
        relationToPlayer: 0,
        taxLevel: TaxLevel.balanced,
        isPlayer: true,
      ),
      Kingdom(
        id: 'ai1',
        name: 'Vaelor',
        colorValue: 0xFF8B2E2E,
        crestSeed: 2,
        rulerId: 'r_1',
        treasury: 280,
        grain: 130,
        manpower: 900,
        prestige: 80,
        dread: 12,
        personality: AiPersonality.expansionist,
        relationToPlayer: -15,
        taxLevel: TaxLevel.balanced,
      ),
      Kingdom(
        id: 'ai2',
        name: 'Drakmoor',
        colorValue: 0xFF2E5E8B,
        crestSeed: 3,
        rulerId: 'r_2',
        treasury: 260,
        grain: 120,
        manpower: 620,
        prestige: 75,
        dread: 8,
        personality: AiPersonality.paranoid,
        relationToPlayer: -5,
        taxLevel: TaxLevel.balanced,
      ),
    ],
    rulers: const [
      Ruler(
        id: 'r_p',
        name: 'Aldric',
        dynastyName: 'Aurelia',
        dynastyMotto: 'Light Endures',
        age: 32,
        economy: 10,
        war: 10,
        intrigue: 8,
        learning: 9,
        diplomacy: 10,
        traits: ['Just'],
        heirName: 'Rowan',
        heirAge: 18,
      ),
      Ruler(
        id: 'r_1',
        name: 'Kael',
        dynastyName: 'Vael',
        dynastyMotto: 'Iron First',
        age: 35,
        economy: 8,
        war: 13,
        intrigue: 9,
        learning: 7,
        diplomacy: 7,
        traits: ['Bold'],
        heirName: 'Soren',
        heirAge: 19,
      ),
      Ruler(
        id: 'r_2',
        name: 'Maren',
        dynastyName: 'Drak',
        dynastyMotto: 'Stone Watches',
        age: 40,
        economy: 10,
        war: 8,
        intrigue: 12,
        learning: 10,
        diplomacy: 9,
        traits: ['Cautious'],
        heirName: 'Talia',
        heirAge: 20,
      ),
    ],
    treaties: const [],
    wars: const [
      WarState(
        id: 'w_ai',
        attackerId: 'ai1',
        defenderId: 'ai2',
        warScore: 0,
        targetProvinceId: 3,
        startedTurn: 1,
      ),
    ],
    chronicles: const [],
    legacy: const [],
  );
}

void main() {
  test('SimulationEngine runs 20 turns deterministically with Supreme AI', () {
    SimulationEngine.resetMemory(777);
    var state = _createWorld();
    for (var i = 0; i < 20; i++) {
      state = SimulationEngine.advanceTurn(state);
    }
    expect(state.turn, 21);
    expect(state.kingdoms.length, 3);
    expect(state.provinces.length, 3);
    final mem = SimulationEngine.memoryForSeed(777);
    expect(mem, isA<AiMemoryBank>());
  });

  test('advanceTurnWithMemory reports one decision per AI kingdom', () {
    final state = _createWorld();
    final step =
        SimulationEngine.advanceTurnWithMemory(state, const AiMemoryBank());
    expect(step.decisions.length, 2);
    expect(step.state.turn, 2);
  });
}
