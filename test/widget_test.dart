import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_ash_and_crown/domain/engine/map_generator.dart';

void main() {
  test('Sovereign world initializes cleanly for UI shell', () {
    final state = MapGenerator.generateWorld(114207);
    expect(state.playerKingdom.isPlayer, isTrue);
    expect(state.provinces, isNotEmpty);
    expect(state.chronicles, isNotEmpty);
  });
}
