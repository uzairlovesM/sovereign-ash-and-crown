import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_ash_and_crown/domain/engine/map_generator.dart';
import 'package:sovereign_ash_and_crown/domain/engine/treaty_scorer.dart';
import 'package:sovereign_ash_and_crown/domain/models/treaty.dart';

void main() {
  test('TreatyScorer adds transparent factors and rewards tribute', () {
    final state = MapGenerator.generateWorld(99);
    final target = state.kingdoms.firstWhere((k) => !k.isPlayer);

    final base = TreatyScorer.evaluate(
      player: state.playerKingdom,
      playerRuler: state.playerRuler,
      target: target,
      clauses: const [TreatyClause.alliance],
      alreadyAtWar: false,
    );
    final sweetened = TreatyScorer.evaluate(
      player: state.playerKingdom,
      playerRuler: state.playerRuler,
      target: target,
      clauses: const [TreatyClause.alliance, TreatyClause.tributeOffered],
      alreadyAtWar: false,
    );

    expect(sweetened.total, greaterThan(base.total));
    expect(base.factors, isNotEmpty);
  });
}
