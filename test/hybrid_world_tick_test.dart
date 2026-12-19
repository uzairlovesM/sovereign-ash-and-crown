import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_ash_and_crown/domain/engine/hybrid_world_systems.dart';
import 'package:sovereign_ash_and_crown/domain/engine/hybrid_world_tick.dart';
import 'package:sovereign_ash_and_crown/domain/models/game_state.dart';
import 'package:sovereign_ash_and_crown/domain/models/kingdom.dart';
import 'package:sovereign_ash_and_crown/domain/models/province.dart';
import 'package:sovereign_ash_and_crown/domain/models/ruler.dart';
import 'package:sovereign_ash_and_crown/domain/models/war.dart';

GameState _world() => const GameState(
      seed: 808,
      turn: 3,
      playerKingdomId: 'p',
      provinces: [
        Province(
          id: 1,
          name: 'Capital',
          center: Offset(10, 10),
          polygon: [Offset(0, 0), Offset(20, 0), Offset(20, 20)],
          neighborIds: [2],
          biome: Biome.plains,
          ownerId: 'p',
          population: 1000,
          goldYield: 35,
          grainYield: 20,
          unrest: 10,
          fortLevel: 1,
          isCapital: true,
        ),
        Province(
          id: 2,
          name: 'Border Keep',
          center: Offset(35, 10),
          polygon: [Offset(20, 0), Offset(40, 0), Offset(40, 20)],
          neighborIds: [1],
          biome: Biome.highland,
          ownerId: 'p',
          population: 800,
          goldYield: 25,
          grainYield: 18,
          unrest: 15,
          fortLevel: 2,
        ),
        Province(
          id: 3,
          name: 'Isolated Island',
          center: Offset(90, 10),
          polygon: [Offset(80, 0), Offset(100, 0), Offset(100, 20)],
          neighborIds: [],
          biome: Biome.coast,
          ownerId: 'p',
          population: 400,
          goldYield: 15,
          grainYield: 10,
          unrest: 12,
          fortLevel: 1,
        ),
      ],
      kingdoms: [
        Kingdom(
          id: 'p',
          name: 'Aurelia',
          colorValue: 0xFFC59B38,
          crestSeed: 1,
          rulerId: 'rp',
          treasury: 600,
          grain: 10,
          manpower: 900,
          prestige: 100,
          dread: 10,
          personality: AiPersonality.honorable,
          relationToPlayer: 0,
          taxLevel: TaxLevel.balanced,
          isPlayer: true,
        ),
      ],
      rulers: [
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
      ],
      treaties: [],
      wars: [
        WarState(
          id: 'w1',
          attackerId: 'enemy',
          defenderId: 'p',
          warScore: 0,
          targetProvinceId: 2,
          startedTurn: 2,
        ),
      ],
      chronicles: [],
      legacy: [],
    );

void main() {
  test('HybridWorldTickEngine advances market, sieges, supply BFS, and timelapse', () {
    HybridWorldTickEngine.resetSeed(808);
    final state = _world();
    final s1 = HybridWorldTickEngine.advanceTurn(state);
    final s2 = HybridWorldTickEngine.advanceTurn(state, previous: s1);

    expect(s2.market.priceOf(MarketGood.iron), greaterThan(MarketGood.iron.basePrice));
    expect(s2.sieges.length, 1);
    expect(s2.sieges.first.progress, greaterThan(s1.sieges.first.progress));
    expect(s2.cutOffProvinceIds.contains(3), isTrue);
    expect(s2.cutOffProvinceIds.contains(2), isFalse);
    expect(s2.timelapse.length, 3);
  });
}
