import 'chronicle_event.dart';
import 'kingdom.dart';
import 'province.dart';
import 'ruler.dart';
import 'treaty.dart';
import 'war.dart';

class GameState {
  const GameState({
    required this.seed,
    required this.turn,
    required this.playerKingdomId,
    required this.provinces,
    required this.kingdoms,
    required this.rulers,
    required this.treaties,
    required this.wars,
    required this.chronicles,
    required this.legacy,
    this.selectedProvinceId,
  });

  final int seed;
  final int turn;
  final String playerKingdomId;
  final List<Province> provinces;
  final List<Kingdom> kingdoms;
  final List<Ruler> rulers;
  final List<Treaty> treaties;
  final List<WarState> wars;
  final List<ChronicleEvent> chronicles;
  final List<LegacyRecord> legacy;
  final int? selectedProvinceId;

  int get year => 1142 + (turn ~/ 4);

  String get season => const ['Spring', 'Summer', 'Autumn', 'Winter'][turn % 4];

  Kingdom get playerKingdom =>
      kingdoms.firstWhere((k) => k.id == playerKingdomId);

  Ruler get playerRuler =>
      rulers.firstWhere((r) => r.id == playerKingdom.rulerId);

  List<Province> provincesOwnedBy(String kingdomId) =>
      provinces.where((p) => p.ownerId == kingdomId).toList();

  int goldIncomeFor(String kingdomId) {
    final k = kingdoms.firstWhere((e) => e.id == kingdomId);
    final base = provincesOwnedBy(kingdomId).fold<int>(0, (s, p) => s + p.goldYield);
    final taxMult = switch (k.taxLevel) {
      TaxLevel.low => 0.78,
      TaxLevel.balanced => 1.0,
      TaxLevel.harsh => 1.32,
    };
    final tradeBonus = treaties
            .where((t) => t.involves(kingdomId) && t.clauses.contains(TreatyClause.tradeAgreement))
            .length *
        18;
    return (base * taxMult).round() + tradeBonus;
  }

  int grainIncomeFor(String kingdomId) {
    return provincesOwnedBy(kingdomId).fold<int>(0, (s, p) => s + p.grainYield);
  }

  GameState copyWith({
    int? turn,
    List<Province>? provinces,
    List<Kingdom>? kingdoms,
    List<Ruler>? rulers,
    List<Treaty>? treaties,
    List<WarState>? wars,
    List<ChronicleEvent>? chronicles,
    List<LegacyRecord>? legacy,
    int? selectedProvinceId,
    bool clearSelection = false,
  }) {
    return GameState(
      seed: seed,
      turn: turn ?? this.turn,
      playerKingdomId: playerKingdomId,
      provinces: provinces ?? this.provinces,
      kingdoms: kingdoms ?? this.kingdoms,
      rulers: rulers ?? this.rulers,
      treaties: treaties ?? this.treaties,
      wars: wars ?? this.wars,
      chronicles: chronicles ?? this.chronicles,
      legacy: legacy ?? this.legacy,
      selectedProvinceId: clearSelection
          ? null
          : (selectedProvinceId ?? this.selectedProvinceId),
    );
  }

  Map<String, dynamic> toJson() => {
        'seed': seed,
        'turn': turn,
        'playerId': playerKingdomId,
        'provinces': provinces.map((p) => p.toJson()).toList(),
        'kingdoms': kingdoms.map((k) => k.toJson()).toList(),
        'rulers': rulers.map((r) => r.toJson()).toList(),
        'treaties': treaties.map((t) => t.toJson()).toList(),
        'wars': wars.map((w) => w.toJson()).toList(),
        'chronicles': chronicles.take(60).map((c) => c.toJson()).toList(),
        'legacy': legacy.map((l) => l.toJson()).toList(),
      };

  factory GameState.fromJson(Map<String, dynamic> json) => GameState(
        seed: json['seed'] as int,
        turn: json['turn'] as int,
        playerKingdomId: json['playerId'] as String,
        provinces: (json['provinces'] as List<dynamic>)
            .map((e) => Province.fromJson(e as Map<String, dynamic>))
            .toList(),
        kingdoms: (json['kingdoms'] as List<dynamic>)
            .map((e) => Kingdom.fromJson(e as Map<String, dynamic>))
            .toList(),
        rulers: (json['rulers'] as List<dynamic>)
            .map((e) => Ruler.fromJson(e as Map<String, dynamic>))
            .toList(),
        treaties: (json['treaties'] as List<dynamic>)
            .map((e) => Treaty.fromJson(e as Map<String, dynamic>))
            .toList(),
        wars: (json['wars'] as List<dynamic>)
            .map((e) => WarState.fromJson(e as Map<String, dynamic>))
            .toList(),
        chronicles: (json['chronicles'] as List<dynamic>)
            .map((e) => ChronicleEvent.fromJson(e as Map<String, dynamic>))
            .toList(),
        legacy: (json['legacy'] as List<dynamic>)
            .map((e) => LegacyRecord.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
