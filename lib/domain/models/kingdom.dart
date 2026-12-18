enum AiPersonality { greedy, paranoid, expansionist, honorable }

enum TaxLevel { low, balanced, harsh }

class Kingdom {
  const Kingdom({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.crestSeed,
    required this.rulerId,
    required this.treasury,
    required this.grain,
    required this.manpower,
    required this.prestige,
    required this.dread,
    required this.personality,
    required this.relationToPlayer,
    required this.taxLevel,
    this.isPlayer = false,
  });

  final String id;
  final String name;
  final int colorValue;
  final int crestSeed;
  final String rulerId;
  final int treasury;
  final int grain;
  final int manpower;
  final int prestige;
  final int dread;
  final AiPersonality personality;
  final int relationToPlayer; // -100..100
  final TaxLevel taxLevel;
  final bool isPlayer;

  Kingdom copyWith({
    String? rulerId,
    int? treasury,
    int? grain,
    int? manpower,
    int? prestige,
    int? dread,
    int? relationToPlayer,
    TaxLevel? taxLevel,
  }) {
    return Kingdom(
      id: id,
      name: name,
      colorValue: colorValue,
      crestSeed: crestSeed,
      rulerId: rulerId ?? this.rulerId,
      treasury: treasury ?? this.treasury,
      grain: grain ?? this.grain,
      manpower: (manpower ?? this.manpower).clamp(0, 999999),
      prestige: (prestige ?? this.prestige).clamp(0, 999999),
      dread: (dread ?? this.dread).clamp(0, 100),
      personality: personality,
      relationToPlayer: (relationToPlayer ?? this.relationToPlayer).clamp(-100, 100),
      taxLevel: taxLevel ?? this.taxLevel,
      isPlayer: isPlayer,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'color': colorValue,
        'crest': crestSeed,
        'rulerId': rulerId,
        'treasury': treasury,
        'grain': grain,
        'manpower': manpower,
        'prestige': prestige,
        'dread': dread,
        'personality': personality.name,
        'rel': relationToPlayer,
        'tax': taxLevel.name,
        'isPlayer': isPlayer,
      };

  factory Kingdom.fromJson(Map<String, dynamic> json) => Kingdom(
        id: json['id'] as String,
        name: json['name'] as String,
        colorValue: json['color'] as int,
        crestSeed: json['crest'] as int,
        rulerId: json['rulerId'] as String,
        treasury: json['treasury'] as int,
        grain: json['grain'] as int,
        manpower: json['manpower'] as int,
        prestige: json['prestige'] as int,
        dread: json['dread'] as int,
        personality: AiPersonality.values.byName(json['personality'] as String),
        relationToPlayer: json['rel'] as int,
        taxLevel: TaxLevel.values.byName(json['tax'] as String),
        isPlayer: (json['isPlayer'] as bool?) ?? false,
      );
}
