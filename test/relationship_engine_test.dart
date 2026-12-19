import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_ash_and_crown/domain/engine/relationship_engine.dart';
import 'package:sovereign_ash_and_crown/domain/models/game_state.dart';
import 'package:sovereign_ash_and_crown/domain/models/kingdom.dart';
import 'package:sovereign_ash_and_crown/domain/models/province.dart';
import 'package:sovereign_ash_and_crown/domain/models/ruler.dart';
import 'package:sovereign_ash_and_crown/domain/models/treaty.dart';
import 'package:sovereign_ash_and_crown/domain/models/war.dart';

GameState _fixtureState({
  List<Treaty> treaties = const [],
  List<WarState> wars = const [],
}) {
  return GameState(
    seed: 101,
    turn: 5,
    playerKingdomId: 'p',
    provinces: const [
      Province(
        id: 1,
        name: 'Aurelia Keep',
        center: Offset(100, 100),
        polygon: [Offset(0, 0), Offset(50, 0), Offset(50, 50)],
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
        name: 'Vaelhold',
        center: Offset(160, 100),
        polygon: [Offset(50, 0), Offset(100, 0), Offset(100, 50)],
        neighborIds: [1],
        biome: Biome.highland,
        ownerId: 'k1',
        population: 900,
        goldYield: 30,
        grainYield: 18,
        unrest: 15,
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
        name: 'Vaelor',
        colorValue: 0xFF8B2E2E,
        crestSeed: 2,
        rulerId: 'r1',
        treasury: 250,
        grain: 120,
        manpower: 650,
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
        treasury: 400,
        grain: 110,
        manpower: 500,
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
        dynastyName: 'Vael',
        dynastyMotto: 'Honor Above All',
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
        age: 42,
        economy: 14,
        war: 7,
        intrigue: 11,
        learning: 8,
        diplomacy: 9,
        traits: ['Greedy'],
      ),
    ],
    treaties: treaties,
    wars: wars,
    chronicles: const [],
    legacy: const [],
  );
}

void main() {
  test('Relationship scores strictly stay within 0..100 and record history', () {
    final state = _fixtureState();
    var matrix = RelationshipMatrix.fromGameState(state);

    for (var i = 0; i < 12; i++) {
      matrix = matrix.recordEvent(
        state: state,
        sourceId: 'k1',
        targetId: 'p',
        event: RelationshipEventType.giftGold,
      );
    }
    expect(matrix.scoreBetween('k1', 'p'), 100);
    expect(matrix.entryBetween('k1', 'p', 5).tier, RelationshipTier.bloodBound);
    expect(matrix.entryBetween('k1', 'p', 5).history, isNotEmpty);

    for (var i = 0; i < 12; i++) {
      matrix = matrix.recordEvent(
        state: state,
        sourceId: 'k1',
        targetId: 'p',
        event: RelationshipEventType.brokeTruce,
      );
    }
    expect(matrix.scoreBetween('k1', 'p'), 0);
    expect(matrix.entryBetween('k1', 'p', 5).tier, RelationshipTier.swornEnemy);
  });

  test('Greedy kingdoms value gifts more than neutral baseline', () {
    final state = _fixtureState();
    final initial = RelationshipMatrix.fromGameState(state);
    final updated = initial.recordEvent(
      state: state,
      sourceId: 'k2',
      targetId: 'p',
      event: RelationshipEventType.giftGold,
    );
    final delta = updated.scoreBetween('k2', 'p') - initial.scoreBetween('k2', 'p');
    expect(delta, greaterThan(RelationshipEventType.giftGold.baseDelta));
  });

  test('Active war drops score and trade agreement raises score via drift', () {
    final warState = _fixtureState(
      wars: const [
        WarState(
          id: 'w1',
          attackerId: 'p',
          defenderId: 'k1',
          warScore: 10,
          targetProvinceId: 2,
          startedTurn: 4,
        ),
      ],
      treaties: const [
        Treaty(
          id: 't1',
          kingdomA: 'p',
          kingdomB: 'k2',
          clauses: [TreatyClause.tradeAgreement],
          expiresTurn: 20,
        ),
      ],
    );
    final base = RelationshipMatrix.fromGameState(warState);
    final after = base.advanceTurnDrift(warState);
    expect(after.scoreBetween('k1', 'p'), lessThan(base.scoreBetween('k1', 'p')));
    expect(after.scoreBetween('k2', 'p'), greaterThan(base.scoreBetween('k2', 'p')));
  });

  test('JSON serialization round-trips exact scores and history', () {
    final state = _fixtureState();
    final matrix = RelationshipMatrix.fromGameState(state).recordEvent(
      state: state,
      sourceId: 'k1',
      targetId: 'p',
      event: RelationshipEventType.spyCaught,
    );
    final decoded = RelationshipMatrix.fromJson(matrix.toJson());
    expect(decoded.scoreBetween('k1', 'p'), matrix.scoreBetween('k1', 'p'));
    expect(
      decoded.entryBetween('k1', 'p', 5).history.first.type,
      RelationshipEventType.spyCaught,
    );
  });

  test('Modifiers match 0..100 relationship tiers', () {
    expect(RelationshipMatrix.warAggressionMultiplier(10), greaterThan(1.5));
    expect(RelationshipMatrix.warAggressionMultiplier(95), lessThan(0.2));
    expect(RelationshipMatrix.tradeYieldMultiplier(95), greaterThan(1.25));
    expect(RelationshipMatrix.treatyAcceptanceModifier(90), greaterThan(20));
    expect(RelationshipMatrix.treatyAcceptanceModifier(10), lessThan(-20));
  });
}
