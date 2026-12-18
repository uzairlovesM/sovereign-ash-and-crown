import 'dart:ui';

enum Biome { plains, forest, highland, coast, desert }

class Province {
  const Province({
    required this.id,
    required this.name,
    required this.center,
    required this.polygon,
    required this.neighborIds,
    required this.biome,
    required this.ownerId,
    required this.population,
    required this.goldYield,
    required this.grainYield,
    required this.unrest,
    required this.fortLevel,
    this.isCapital = false,
  });

  final int id;
  final String name;
  final Offset center;
  final List<Offset> polygon;
  final List<int> neighborIds;
  final Biome biome;
  final String ownerId;
  final int population;
  final int goldYield;
  final int grainYield;
  final int unrest; // 0..100
  final int fortLevel; // 1..4
  final bool isCapital;

  Province copyWith({
    String? ownerId,
    int? population,
    int? goldYield,
    int? grainYield,
    int? unrest,
    int? fortLevel,
  }) {
    return Province(
      id: id,
      name: name,
      center: center,
      polygon: polygon,
      neighborIds: neighborIds,
      biome: biome,
      ownerId: ownerId ?? this.ownerId,
      population: population ?? this.population,
      goldYield: goldYield ?? this.goldYield,
      grainYield: grainYield ?? this.grainYield,
      unrest: (unrest ?? this.unrest).clamp(0, 100),
      fortLevel: (fortLevel ?? this.fortLevel).clamp(1, 4),
      isCapital: isCapital,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'cx': center.dx,
        'cy': center.dy,
        'poly': polygon.map((p) => [p.dx, p.dy]).toList(),
        'n': neighborIds,
        'biome': biome.name,
        'ownerId': ownerId,
        'pop': population,
        'gold': goldYield,
        'grain': grainYield,
        'unrest': unrest,
        'fort': fortLevel,
        'cap': isCapital,
      };

  factory Province.fromJson(Map<String, dynamic> json) {
    final rawPoly = (json['poly'] as List<dynamic>)
        .map((e) => Offset(
              ((e as List<dynamic>)[0] as num).toDouble(),
              (e[1] as num).toDouble(),
            ))
        .toList();
    return Province(
      id: json['id'] as int,
      name: json['name'] as String,
      center: Offset(
        (json['cx'] as num).toDouble(),
        (json['cy'] as num).toDouble(),
      ),
      polygon: rawPoly,
      neighborIds: (json['n'] as List<dynamic>).cast<int>(),
      biome: Biome.values.byName(json['biome'] as String),
      ownerId: json['ownerId'] as String,
      population: json['pop'] as int,
      goldYield: json['gold'] as int,
      grainYield: json['grain'] as int,
      unrest: json['unrest'] as int,
      fortLevel: json['fort'] as int,
      isCapital: (json['cap'] as bool?) ?? false,
    );
  }
}
