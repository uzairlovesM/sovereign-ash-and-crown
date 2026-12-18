import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_ash_and_crown/domain/engine/map_generator.dart';

void main() {
  test('MapGenerator produces deterministic continent with 6 kingdoms', () {
    final a = MapGenerator.generateWorld(42);
    final b = MapGenerator.generateWorld(42);

    expect(a.kingdoms.length, 6);
    expect(a.provinces.length, b.provinces.length);
    expect(a.provinces.first.name, b.provinces.first.name);
    expect(a.provinces.every((p) => p.polygon.length >= 3), isTrue);
    expect(a.provinces.any((p) => p.ownerId == a.playerKingdomId), isTrue);
  });
}
