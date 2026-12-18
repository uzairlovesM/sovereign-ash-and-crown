import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_ash_and_crown/domain/engine/map_generator.dart';
import 'package:sovereign_ash_and_crown/domain/engine/simulation_engine.dart';
import 'package:sovereign_ash_and_crown/domain/models/kingdom.dart';

void main() {
  test('SimulationEngine advances turn and updates treasury', () {
    final initial = MapGenerator.generateWorld(7);
    final startGold = initial.playerKingdom.treasury;

    final next = SimulationEngine.advanceTurn(initial);

    expect(next.turn, 1);
    expect(next.season, 'Summer');
    expect(next.playerKingdom.treasury, greaterThan(startGold));
  });

  test('Harsh taxes increase unrest breakdown', () {
    final initial = MapGenerator.generateWorld(7);
    final harsh = initial.playerKingdom.copyWith(taxLevel: TaxLevel.harsh);
    final prov = initial.provincesOwnedBy(harsh.id).first;
    final factors = SimulationEngine.unrestBreakdown(prov, harsh);
    expect(factors.any((f) => f.delta > 0), isTrue);
  });
}
