import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_ash_and_crown/core/persistence/ai_state_bundle.dart';
import 'package:sovereign_ash_and_crown/domain/engine/ai_supreme_brain.dart';
import 'package:sovereign_ash_and_crown/domain/engine/relationship_engine.dart';
import 'package:sovereign_ash_and_crown/domain/engine/simulation_engine.dart';
import 'package:sovereign_ash_and_crown/domain/models/game_state.dart';
import 'package:sovereign_ash_and_crown/domain/models/kingdom.dart';
import 'package:sovereign_ash_and_crown/domain/models/province.dart';
import 'package:sovereign_ash_and_crown/domain/models/ruler.dart';

GameState _sampleState() => const GameState(
      seed: 555,
      turn: 8,
      playerKingdomId: 'p',
      provinces: [
        Province(
          id: 1,
          name: 'Aurelia',
          center: Offset(10, 10),
          polygon: [Offset(0, 0), Offset(20, 0), Offset(20, 20)],
          neighborIds: [],
          biome: Biome.plains,
          ownerId: 'p',
          population: 1000,
          goldYield: 30,
          grainYield: 20,
          unrest: 10,
          fortLevel: 1,
          isCapital: true,
        ),
      ],
      kingdoms: [
        Kingdom(
          id: 'p',
          name: 'Aurelia',
          colorValue: 0xFFC59B38,
          crestSeed: 1,
          rulerId: 'rp',
          treasury: 200,
          grain: 120,
          manpower: 500,
          prestige: 80,
          dread: 10,
          personality: AiPersonality.honorable,
          relationToPlayer: 0,
          taxLevel: TaxLevel.balanced,
          isPlayer: true,
        ),
        Kingdom(
          id: 'k1',
          name: 'Vaelor',
          colorValue: 0xFF8B2E2E,
          crestSeed: 2,
          rulerId: 'r1',
          treasury: 180,
          grain: 110,
          manpower: 520,
          prestige: 70,
          dread: 12,
          personality: AiPersonality.expansionist,
          relationToPlayer: 0,
          taxLevel: TaxLevel.balanced,
        ),
      ],
      rulers: [
        Ruler(
          id: 'rp',
          name: 'Aldric',
          dynastyName: 'Aurelia',
          dynastyMotto: 'Light Endures',
          age: 35,
          economy: 10,
          war: 10,
          intrigue: 8,
          learning: 9,
          diplomacy: 11,
          traits: ['Just'],
        ),
        Ruler(
          id: 'r1',
          name: 'Kael',
          dynastyName: 'Vael',
          dynastyMotto: 'Iron First',
          age: 37,
          economy: 9,
          war: 12,
          intrigue: 9,
          learning: 8,
          diplomacy: 7,
          traits: ['Bold'],
        ),
      ],
      treaties: [],
      wars: [],
      chronicles: [],
      legacy: [],
    );

void main() {
  test('AiStateBundle round-trips grudges, AE, spy alerts, and 0..100 relations', () {
    final state = _sampleState();
    final mem = const AiMemoryBank().recordEvent(
      sourceId: 'k1',
      targetId: 'p',
      grudgeDelta: 34,
      turn: 8,
      reason: 'Broken truce at river ford',
      targetExpansionDelta: 22,
      sourceSpyAlertDelta: 45,
    );
    final rel = RelationshipMatrix.fromGameState(state).recordEvent(
      state: state,
      sourceId: 'k1',
      targetId: 'p',
      event: RelationshipEventType.brokeTruce,
    );

    final bundle = AiStateBundle(
      seed: state.seed,
      turn: state.turn,
      memory: mem,
      relations: rel,
    );

    final encoded = bundle.encodeJsonString();
    final decoded = AiStateBundle.decodeJsonString(encoded);

    expect(decoded.seed, 555);
    expect(decoded.turn, 8);
    expect(decoded.memory.grudgeScore('k1', 'p', 8), 34);
    expect(decoded.memory.expansionThreatOf('p'), 22);
    expect(decoded.memory.spyAlertOf('k1'), 45);
    expect(decoded.relations.scoreBetween('k1', 'p'), rel.scoreBetween('k1', 'p'));

    SimulationEngine.resetMemory(555);
    SimulationEngine.resetRelations(555);
    decoded.applyToSimulation();

    expect(SimulationEngine.memoryForSeed(555).grudgeScore('k1', 'p', 8), 34);
    expect(
      SimulationEngine.relationsForSeed(555).scoreBetween('k1', 'p'),
      rel.scoreBetween('k1', 'p'),
    );
  });

  test('AiStateBundle rejects unsupported future schema version', () {
    expect(
      () => AiStateBundle.fromJson(const {'schema': 99, 'seed': 1, 'turn': 1}),
      throwsFormatException,
    );
  });
}
