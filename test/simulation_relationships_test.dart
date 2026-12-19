import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_ash_and_crown/domain/engine/simulation_engine.dart';
import 'package:sovereign_ash_and_crown/domain/models/game_state.dart';
import 'package:sovereign_ash_and_crown/domain/models/kingdom.dart';
import 'package:sovereign_ash_and_crown/domain/models/province.dart';
import 'package:sovereign_ash_and_crown/domain/models/ruler.dart';
import 'package:sovereign_ash_and_crown/domain/models/treaty.dart';
import 'package:sovereign_ash_and_crown/domain/models/war.dart';

GameState _buildRelWorld() {
  return GameState(
    seed: 909,
    turn: 1,
    playerKingdomId: 'p',
    provinces: const [
      Province(
        id: 1,
        name: 'Aurelia',
        center: Offset(50, 50),
        polygon: [Offset(0, 0), Offset(50, 0), Offset(50, 50)],
        neighborIds: [2],
        biome: Biome.plains,
        ownerId: 'p',
        population: 1000,
        goldYield: 35,
        grainYield: 22,
        unrest: 10,
        fortLevel: 1,
        isCapital: true,
      ),
      Province(
        id: 2,
        name: 'Drakhold',
        center: Offset(120, 50),
        polygon: [Offset(50, 0), Offset(120, 0), Offset(120, 50)],
        neighborIds: [1],
        biome: Biome.highland,
        ownerId: 'k1',
        population: 900,
        goldYield: 30,
        grainYield: 20,
        unrest: 12,
        fortLevel: 1,
        isCapital: true,
      ),
    ],
    kingdoms: const [
      Kingdom(
        id: 'p',
        name: 'Aurelia',
        colorValue: 0xFFC59B38,
        crestSeed: 1,
        rulerId: 'rp',
        treasury: 300,
        grain: 150,
        manpower: 700,
        prestige: 100,
        dread: 10,
        personality: AiPersonality.honorable,
        relationToPlayer: 0,
        taxLevel: TaxLevel.balanced,
        isPlayer: true,
      ),
      Kingdom(
        id: 'k1',
        name: 'Drakmoor',
        colorValue: 0xFF8B2E2E,
        crestSeed: 2,
        rulerId: 'r1',
        treasury: 280,
        grain: 140,
        manpower: 680,
        prestige: 90,
        dread: 10,
        personality: AiPersonality.honorable,
        relationToPlayer: 0,
        taxLevel: TaxLevel.balanced,
      ),
      Kingdom(
        id: 'k2',
        name: 'Miregold',
        colorValue: 0xFF2E5E8B,
        crestSeed: 3,
        rulerId: 'r2',
        treasury: 320,
        grain: 140,
        manpower: 600,
        prestige: 80,
        dread: 5,
        personality: AiPersonality.greedy,
        relationToPlayer: 0,
        taxLevel: TaxLevel.balanced,
      ),
    ],
    rulers: const [
      Ruler(
        id: 'rp',
        name: 'Aldric',
        dynastyName: 'Aurelia',
        dynastyMotto: 'Light Endures',
        age: 34,
        economy: 10,
        war: 10,
        intrigue: 8,
        learning: 9,
        diplomacy: 10,
        traits: ['Just'],
      ),
      Ruler(
        id: 'r1',
        name: 'Kael',
        dynastyName: 'Drak',
        dynastyMotto: 'Stone Watches',
        age: 38,
        economy: 9,
        war: 11,
        intrigue: 8,
        learning: 9,
        diplomacy: 9,
        traits: ['Honorable'],
      ),
      Ruler(
        id: 'r2',
        name: 'Orin',
        dynastyName: 'Mire',
        dynastyMotto: 'Coin Is Crown',
        age: 40,
        economy: 12,
        war: 7,
        intrigue: 10,
        learning: 8,
        diplomacy: 9,
        traits: ['Greedy'],
      ),
    ],
    treaties: const [
      Treaty(
        id: 't_trade',
        kingdomA: 'p',
        kingdomB: 'k2',
        clauses: [TreatyClause.tradeAgreement],
        expiresTurn: 30,
      ),
    ],
    wars: const [
      WarState(
        id: 'w_live',
        attackerId: 'p',
        defenderId: 'k1',
        warScore: 0,
        targetProvinceId: 2,
        startedTurn: 1,
      ),
    ],
    chronicles: const [],
    legacy: const [],
  );
}

void main() {
  test('SimulationEngine updates 0..100 relationships and syncs legacy field', () {
    SimulationEngine.resetMemory(909);
    SimulationEngine.resetRelations(909);
    var state = _buildRelWorld();

    for (var i = 0; i < 4; i++) {
      state = SimulationEngine.advanceTurn(state);
    }

    final rel = SimulationEngine.relationsForSeed(909);
    expect(rel.scoreBetween('k1', 'p'), lessThan(50));
    expect(rel.scoreBetween('k2', 'p'), greaterThan(50));

    final k1 = state.kingdoms.firstWhere((k) => k.id == 'k1');
    final k2 = state.kingdoms.firstWhere((k) => k.id == 'k2');
    expect(k1.relationToPlayer, lessThan(0));
    expect(k2.relationToPlayer, greaterThan(0));
  });
}
