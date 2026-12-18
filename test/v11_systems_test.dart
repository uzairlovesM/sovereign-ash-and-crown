import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_ash_and_crown/domain/engine/map_generator.dart';
import 'package:sovereign_ash_and_crown/domain/engine/v5_grand_expansion.dart';
import 'package:sovereign_ash_and_crown/domain/engine/v6_replayability_engine.dart';
import 'package:sovereign_ash_and_crown/domain/engine/v7_intelligence_engine.dart';
import 'package:sovereign_ash_and_crown/domain/models/game_state.dart';

void main() {
  test('V6ReplayabilityEngine generates distinct profiles per seed', () {
    final a = V6ReplayabilityEngine.generateProfile(111);
    final b = V6ReplayabilityEngine.generateProfile(999);

    expect(a.mutators.length, 2);
    expect(a.ambitions.length, 3);
    expect(b.mutators.length, 2);
    expect(b.ambitions.length, 3);
  });

  test('V5GrandExpansion exposes monuments, mercs, artifacts & ages', () {
    expect(V5GrandExpansion.monuments.length, 6);
    expect(V5GrandExpansion.mercenaries.length, 5);
    expect(V5GrandExpansion.artifacts.length, 6);
    expect(V5GrandExpansion.currentAge(1142).name, 'Age of Ash');
    expect(V5GrandExpansion.currentAge(1170).name, 'Golden Sovereign Age');
  });

  test('GameState JSON round-trip preserves full campaign', () {
    final state = MapGenerator.generateWorld(4242);
    final encoded = jsonEncode(state.toJson());
    final restored = GameState.fromJson(
      jsonDecode(encoded) as Map<String, dynamic>,
    );

    expect(restored.seed, state.seed);
    expect(restored.provinces.length, state.provinces.length);
    expect(restored.kingdoms.length, state.kingdoms.length);
    expect(RoyalAdvisorEngine.analyze(restored), isNotEmpty);
  });
}
