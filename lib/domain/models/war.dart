class BattleOption {
  const BattleOption({
    required this.id,
    required this.label,
    required this.riskTag,
    required this.description,
    required this.scoreSwing,
    required this.manpowerCost,
  });

  final String id;
  final String label;
  final String riskTag;
  final String description;
  final int scoreSwing;
  final int manpowerCost;
}

class WarState {
  const WarState({
    required this.id,
    required this.attackerId,
    required this.defenderId,
    required this.warScore, // -100..100 from attacker perspective
    required this.targetProvinceId,
    required this.startedTurn,
    this.pendingBattleTitle,
  });

  final String id;
  final String attackerId;
  final String defenderId;
  final int warScore;
  final int targetProvinceId;
  final int startedTurn;
  final String? pendingBattleTitle;

  WarState copyWith({
    int? warScore,
    String? pendingBattleTitle,
    bool clearBattle = false,
  }) {
    return WarState(
      id: id,
      attackerId: attackerId,
      defenderId: defenderId,
      warScore: (warScore ?? this.warScore).clamp(-100, 100),
      targetProvinceId: targetProvinceId,
      startedTurn: startedTurn,
      pendingBattleTitle: clearBattle
          ? null
          : (pendingBattleTitle ?? this.pendingBattleTitle),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'att': attackerId,
        'def': defenderId,
        'score': warScore,
        'prov': targetProvinceId,
        'start': startedTurn,
        'battle': pendingBattleTitle,
      };

  factory WarState.fromJson(Map<String, dynamic> json) => WarState(
        id: json['id'] as String,
        attackerId: json['att'] as String,
        defenderId: json['def'] as String,
        warScore: json['score'] as int,
        targetProvinceId: json['prov'] as int,
        startedTurn: json['start'] as int,
        pendingBattleTitle: json['battle'] as String?,
      );
}
