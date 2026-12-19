import 'dart:convert';

import '../../domain/engine/ai_supreme_brain.dart';
import '../../domain/engine/relationship_engine.dart';
import '../../domain/engine/simulation_engine.dart';
import '../../domain/models/game_state.dart';

/// Serializable persistence bundle capturing both [AiMemoryBank] (grudges,
/// aggressive expansion, spy alert levels, war exhaustion) and the 0..100
/// [RelationshipMatrix] (scores + event history) alongside a schema version.
///
/// Designed to plug directly into external SHA-256 verified `.sov` saves
/// without modifying legacy [GameState] JSON fields.
class AiStateBundle {
  const AiStateBundle({
    required this.seed,
    required this.turn,
    required this.memory,
    required this.relations,
    this.schemaVersion = currentSchemaVersion,
  });

  static const int currentSchemaVersion = 1;

  final int seed;
  final int turn;
  final int schemaVersion;
  final AiMemoryBank memory;
  final RelationshipMatrix relations;

  /// Captures the active in-session AI memory and 0..100 relationships for [state].
  factory AiStateBundle.captureFromSimulation(GameState state) {
    return AiStateBundle(
      seed: state.seed,
      turn: state.turn,
      memory: SimulationEngine.memoryForSeed(state.seed),
      relations: SimulationEngine.relationsForSeed(state.seed, state: state),
    );
  }

  /// Restores both AI memory and 0..100 relationships into [SimulationEngine].
  void applyToSimulation() {
    SimulationEngine.restoreMemory(seed, memory);
    SimulationEngine.restoreRelations(seed, relations);
  }

  Map<String, dynamic> toJson() => {
        'schema': schemaVersion,
        'seed': seed,
        'turn': turn,
        'memory': _memoryToJson(memory),
        'relations': relations.toJson(),
      };

  factory AiStateBundle.fromJson(Map<String, dynamic> json) {
    final schema = (json['schema'] as int?) ?? 1;
    if (schema > currentSchemaVersion) {
      throw FormatException(
        'Unsupported AiStateBundle schema version: $schema',
      );
    }
    return AiStateBundle(
      schemaVersion: schema,
      seed: json['seed'] as int,
      turn: json['turn'] as int,
      memory: _memoryFromJson(
        (json['memory'] as Map<String, dynamic>?) ?? const {},
      ),
      relations: RelationshipMatrix.fromJson(
        (json['relations'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }

  String encodeJsonString() => jsonEncode(toJson());

  factory AiStateBundle.decodeJsonString(String raw) {
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return AiStateBundle.fromJson(decoded);
  }

  static Map<String, dynamic> _memoryToJson(AiMemoryBank bank) => {
        'grudges': bank.grudges.map((k, v) => MapEntry(k, v.toJson())),
        'ae': bank.aggressiveExpansion,
        'spy': bank.spyAlertLevel,
        'exh': bank.warExhaustion,
      };

  static AiMemoryBank _memoryFromJson(Map<String, dynamic> json) {
    final rawGrudges = (json['grudges'] as Map<String, dynamic>?) ?? const {};
    final grudges = <String, AiGrudgeEntry>{};
    for (final e in rawGrudges.entries) {
      grudges[e.key] =
          AiGrudgeEntry.fromJson(e.value as Map<String, dynamic>);
    }

    Map<String, int> readIntMap(String key) {
      final raw = (json[key] as Map<String, dynamic>?) ?? const {};
      return raw.map((k, v) => MapEntry(k, (v as num).toInt()));
    }

    return AiMemoryBank(
      grudges: grudges,
      aggressiveExpansion: readIntMap('ae'),
      spyAlertLevel: readIntMap('spy'),
      warExhaustion: readIntMap('exh'),
    );
  }
}
