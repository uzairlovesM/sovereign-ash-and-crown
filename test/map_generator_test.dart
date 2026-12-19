import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_ash_and_crown/core/persistence/verified_save_store.dart';
import 'package:sovereign_ash_and_crown/domain/engine/grand_ai_and_math.dart';
import 'package:sovereign_ash_and_crown/domain/engine/map_generator.dart';

void main() {
  test('MapGenerator produces deterministic 3200x2200 mega-continent with 18 kingdoms', () {
    final a = MapGenerator.generateWorld(42);
    final b = MapGenerator.generateWorld(42);

    expect(a.kingdoms.length, 18);
    expect(a.provinces.length, greaterThanOrEqualTo(80));
    expect(a.provinces.length, b.provinces.length);
    expect(a.provinces.first.name, b.provinces.first.name);
    expect(a.provinces.every((p) => p.polygon.length >= 3), isTrue);
    expect(a.provinces.any((p) => p.ownerId == a.playerKingdomId), isTrue);
  });

  test('GameClock ticks 1 day at a time cleanly', () {
    expect(const GameClock(0).formatted, '1 Jan 1142');
    expect(const GameClock(30).isMonthEnd, isTrue);
    expect(const GameClock(360).isYearEnd, isTrue);
  });

  test('ResearchTree enforces strict prerequisite gating', () {
    final tier1 = ResearchTree.nodes.firstWhere((n) => n.id == 'coinage');
    final tier2 = ResearchTree.nodes.firstWhere((n) => n.id == 'crop_rotation');
    expect(ResearchTree.canResearch(tier1, {}), isTrue);
    expect(ResearchTree.canResearch(tier2, {}), isFalse);
    expect(ResearchTree.canResearch(tier2, {'coinage'}), isTrue);
  });

  test('VerifiedSaveStore SHA-256 detects tampering', () {
    final sigA = VerifiedSaveStore.computeSignature('{"gold":100}', 1000, 12);
    final sigB = VerifiedSaveStore.computeSignature('{"gold":9999}', 1000, 12);
    expect(sigA, isNot(sigB));
    expect(sigA.length, 64);
  });
}
