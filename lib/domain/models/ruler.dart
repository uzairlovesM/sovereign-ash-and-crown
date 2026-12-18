class Ruler {
  const Ruler({
    required this.id,
    required this.name,
    required this.dynastyName,
    required this.dynastyMotto,
    required this.age,
    required this.economy,
    required this.war,
    required this.intrigue,
    required this.learning,
    required this.diplomacy,
    required this.traits,
    this.heirName,
    this.heirAge,
  });

  final String id;
  final String name;
  final String dynastyName;
  final String dynastyMotto;
  final int age;
  final int economy;
  final int war;
  final int intrigue;
  final int learning;
  final int diplomacy;
  final List<String> traits;
  final String? heirName;
  final int? heirAge;

  int get totalScore => economy + war + intrigue + learning + diplomacy;

  Ruler copyWith({
    String? name,
    int? age,
    int? economy,
    int? war,
    int? intrigue,
    int? learning,
    int? diplomacy,
    List<String>? traits,
    String? heirName,
    int? heirAge,
  }) {
    return Ruler(
      id: id,
      name: name ?? this.name,
      dynastyName: dynastyName,
      dynastyMotto: dynastyMotto,
      age: age ?? this.age,
      economy: economy ?? this.economy,
      war: war ?? this.war,
      intrigue: intrigue ?? this.intrigue,
      learning: learning ?? this.learning,
      diplomacy: diplomacy ?? this.diplomacy,
      traits: traits ?? this.traits,
      heirName: heirName ?? this.heirName,
      heirAge: heirAge ?? this.heirAge,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dynasty': dynastyName,
        'motto': dynastyMotto,
        'age': age,
        'eco': economy,
        'war': war,
        'int': intrigue,
        'lrn': learning,
        'dip': diplomacy,
        'traits': traits,
        'heirName': heirName,
        'heirAge': heirAge,
      };

  factory Ruler.fromJson(Map<String, dynamic> json) => Ruler(
        id: json['id'] as String,
        name: json['name'] as String,
        dynastyName: json['dynasty'] as String,
        dynastyMotto: json['motto'] as String,
        age: json['age'] as int,
        economy: json['eco'] as int,
        war: json['war'] as int,
        intrigue: json['int'] as int,
        learning: json['lrn'] as int,
        diplomacy: json['dip'] as int,
        traits: (json['traits'] as List<dynamic>).cast<String>(),
        heirName: json['heirName'] as String?,
        heirAge: json['heirAge'] as int?,
      );
}

class LegacyRecord {
  const LegacyRecord({
    required this.rulerName,
    required this.dynastyName,
    required this.yearsRuled,
    required this.peakProvinces,
    required this.score,
    required this.epitaph,
  });

  final String rulerName;
  final String dynastyName;
  final int yearsRuled;
  final int peakProvinces;
  final int score;
  final String epitaph;

  Map<String, dynamic> toJson() => {
        'name': rulerName,
        'dynasty': dynastyName,
        'years': yearsRuled,
        'provs': peakProvinces,
        'score': score,
        'epitaph': epitaph,
      };

  factory LegacyRecord.fromJson(Map<String, dynamic> json) => LegacyRecord(
        rulerName: json['name'] as String,
        dynastyName: json['dynasty'] as String,
        yearsRuled: json['years'] as int,
        peakProvinces: json['provs'] as int,
        score: json['score'] as int,
        epitaph: json['epitaph'] as String,
      );
}
