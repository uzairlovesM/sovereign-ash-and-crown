import 'dart:math';
import 'dart:ui';

import '../../core/rng/seeded_rng.dart';
import '../models/chronicle_event.dart';
import '../models/game_state.dart';
import '../models/kingdom.dart';
import '../models/province.dart';
import '../models/ruler.dart';

/// Generates a MASSIVE 2400x1700 deterministic Voronoi continent with
/// 55–70+ organic provinces and 10 distinct kingdoms using half-plane
/// polygon clipping + Lloyd relaxation (zero external dependencies).
class MapGenerator {
  const MapGenerator._();

  static const double worldWidth = 2400;
  static const double worldHeight = 1700;

  static const List<String> _provinceNames = [
    'Alderkeep', 'Ashford', 'Blackmarsh', 'Bramblevale', 'Cinderfall',
    'Crowspire', 'Duskwatch', 'Ebonhold', 'Frostmere', 'Gilded Reach',
    'Grayhaven', 'Highspire', 'Ironford', 'Kingsgate', 'Larkspur',
    'Mistwood', 'Northwatch', 'Oakhaven', 'Pale Ridge', 'Redbarrow',
    'Rookstead', 'Saltwind', 'Shadowfen', 'Silverbrook', 'Stonebridge',
    'Sunspire', 'Thornwall', 'Valeheart', 'Westmarch', 'Wyrmcrest',
    'Amberfield', 'Barrowden', 'Coldwater', 'Deepwood', 'Eastgate',
    'Goldcrest', 'Hearthstone', 'Millford', 'Oldcrown', 'Pinehold',
    'Ravenloft', 'Stormharbor', 'Whitecliff', 'Bloodpine', 'Dawnwatch',
    'Emberkeep', 'Foghollow', 'Greystone', 'Hawkspire', 'Ivoryport',
    'Jadevale', 'Kestrelrun', 'Lionhearth', 'Moonreach', 'Nightfall',
    'Ochreland', 'Pewterford', 'Quartzridge', 'Redhaven', 'Sablewood',
    'Thornkeep', 'Umberglen', 'Verdant', 'Wolfsbane', 'Yewbridge',
    'Zephyrmarch', 'Briarwood', 'Copperhill', 'Driftshore', 'Eldergate',
  ];

  static const List<
      ({
        String name,
        int color,
        AiPersonality personality,
        String dynasty,
        String motto,
      })> _kingdomTemplates = [
    (name: 'Crown of Valen', color: 0xFFC99A3B, personality: AiPersonality.honorable, dynasty: 'Aurelian', motto: 'From Ash, We Endure'),
    (name: 'Ironclad March', color: 0xFFA63D40, personality: AiPersonality.expansionist, dynasty: 'Varrick', motto: 'Steel Before Silk'),
    (name: 'Azure Republic', color: 0xFF3E6E9E, personality: AiPersonality.greedy, dynasty: 'Lorentz', motto: 'Gold Rules Every Throne'),
    (name: 'Sylvan Covenant', color: 0xFF3F7D58, personality: AiPersonality.paranoid, dynasty: 'Thornwell', motto: 'Roots Never Forget'),
    (name: 'Crimson Reach', color: 0xFF8C4B7B, personality: AiPersonality.expansionist, dynasty: 'Morvain', motto: 'Claim What Burns'),
    (name: 'Sunspire Dominion', color: 0xFFB86B35, personality: AiPersonality.honorable, dynasty: 'Solari', motto: 'Unbroken Under Dawn'),
    (name: 'Frostwatch Hold', color: 0xFF537B8A, personality: AiPersonality.paranoid, dynasty: 'Skjold', motto: 'Winter Forges Iron'),
    (name: 'Amber League', color: 0xFF9C8436, personality: AiPersonality.greedy, dynasty: 'Vespera', motto: 'Coin Outlasts Swords'),
    (name: 'Obsidian Compact', color: 0xFF524B61, personality: AiPersonality.expansionist, dynasty: 'Dreadmoor', motto: 'Shadows Own the Night'),
    (name: 'Verdant Barony', color: 0xFF5D8A4E, personality: AiPersonality.honorable, dynasty: 'Greenhall', motto: 'Roots Deep, Spears High'),
  ];

  static GameState generateWorld(int seed) {
    final rng = SeededRng(seed);
    final rawSites = _generateContinentSites(rng);
    final landSites = _performLloydRelaxation(rawSites, iterations: 1);

    final polygons = <List<Offset>>[];
    final adjacency = List.generate(landSites.length, (_) => <int>{});
    for (var i = 0; i < landSites.length; i++) {
      var poly = _boundingBox();
      for (var j = 0; j < landSites.length; j++) {
        if (i == j) continue;
        poly = _clipHalfPlane(poly, landSites[i], landSites[j]);
      }
      polygons.add(_insetAndNoise(poly, landSites[i], rng));
    }

    for (var i = 0; i < landSites.length; i++) {
      for (var j = i + 1; j < landSites.length; j++) {
        final dist = (landSites[i] - landSites[j]).distance;
        if (dist < 285 || _polygonsNear(polygons[i], polygons[j], 18)) {
          adjacency[i].add(j);
          adjacency[j].add(i);
        }
      }
    }

    final kingdoms = <Kingdom>[];
    final rulers = <Ruler>[];
    final rulerNames = [
      'Alistair', 'Sabine', 'Cassian', 'Maren', 'Torin', 'Lyra',
      'Edric', 'Nadia', 'Garrick', 'Helena', 'Roderick', 'Vesper',
    ];
    final traitPool = [
      'Ambitious', 'Shrewd', 'Just', 'Paranoid', 'Chivalrous', 'Scholar',
    ];

    for (var k = 0; k < _kingdomTemplates.length; k++) {
      final tpl = _kingdomTemplates[k];
      final rulerId = 'ruler_$k';
      final kingdomId = 'kingdom_$k';
      rulers.add(
        Ruler(
          id: rulerId,
          name: '${tpl.name.split(' ').last} Sovereign ${rulerNames[k % rulerNames.length]}',
          dynastyName: tpl.dynasty,
          dynastyMotto: tpl.motto,
          age: rng.rangeInt(24, 48),
          economy: rng.rangeInt(6, 14),
          war: rng.rangeInt(6, 14),
          intrigue: rng.rangeInt(5, 13),
          learning: rng.rangeInt(5, 13),
          diplomacy: rng.rangeInt(6, 14),
          traits: [rng.pick(traitPool), rng.pick(traitPool)].toSet().toList(),
          heirName: rulerNames[(k + 6) % rulerNames.length],
          heirAge: rng.rangeInt(4, 18),
        ),
      );
      kingdoms.add(
        Kingdom(
          id: kingdomId,
          name: tpl.name,
          colorValue: tpl.color,
          crestSeed: seed + k * 17,
          rulerId: rulerId,
          treasury: k == 0 ? 280 : rng.rangeInt(180, 340),
          grain: rng.rangeInt(150, 280),
          manpower: rng.rangeInt(950, 1650),
          prestige: k == 0 ? 80 : rng.rangeInt(60, 140),
          dread: rng.rangeInt(5, 25),
          personality: tpl.personality,
          relationToPlayer: k == 0 ? 100 : rng.rangeInt(-25, 35),
          taxLevel: TaxLevel.balanced,
          isPlayer: k == 0,
        ),
      );
    }

    final capitalIndices = <int>[];
    final step = max(1, landSites.length ~/ kingdoms.length);
    for (var k = 0; k < kingdoms.length; k++) {
      capitalIndices.add((k * step) % landSites.length);
    }

    final names = List<String>.from(_provinceNames);
    final provinces = <Province>[];
    for (var i = 0; i < landSites.length; i++) {
      var bestK = 0;
      var bestDist = double.infinity;
      for (var k = 0; k < capitalIndices.length; k++) {
        final d = (landSites[i] - landSites[capitalIndices[k]]).distance;
        if (d < bestDist) {
          bestDist = d;
          bestK = k;
        }
      }
      final isCap = capitalIndices.contains(i);
      final biome = _pickBiome(landSites[i], rng);
      final baseGold = switch (biome) {
        Biome.coast => 28,
        Biome.plains => 24,
        Biome.forest => 19,
        Biome.highland => 21,
        Biome.desert => 16,
      };
      final baseGrain = switch (biome) {
        Biome.plains => 26,
        Biome.coast => 18,
        Biome.forest => 17,
        Biome.highland => 12,
        Biome.desert => 9,
      };
      provinces.add(
        Province(
          id: i,
          name: names[i % names.length],
          center: landSites[i],
          polygon: polygons[i],
          neighborIds: adjacency[i].toList()..sort(),
          biome: biome,
          ownerId: kingdoms[bestK].id,
          population: rng.rangeInt(12, 38) * 100 + (isCap ? 2100 : 0),
          goldYield: baseGold + rng.rangeInt(-4, 9) + (isCap ? 18 : 0),
          grainYield: baseGrain + rng.rangeInt(-3, 8) + (isCap ? 12 : 0),
          unrest: rng.rangeInt(4, 18),
          fortLevel: isCap ? 2 : 1,
          isCapital: isCap,
        ),
      );
    }

    final initialChronicle = ChronicleEvent(
      id: 'init_$seed',
      turn: 0,
      year: 1142,
      season: 'Spring',
      title: 'The Grand Continent Awakens',
      summary:
          'Ten sovereign realms claim ${provinces.length} provinces across the Shattered Continent. Research techs, raise armies, and rule through generations.',
      tone: EventTone.neutral,
    );

    return GameState(
      seed: seed,
      turn: 0,
      playerKingdomId: kingdoms.first.id,
      provinces: provinces,
      kingdoms: kingdoms,
      rulers: rulers,
      treaties: const [],
      wars: const [],
      chronicles: [initialChronicle],
      legacy: const [],
      selectedProvinceId: capitalIndices.first,
    );
  }

  static List<Offset> _generateContinentSites(SeededRng rng) {
    final sites = <Offset>[];
    const cols = 10;
    const rows = 8;
    const padX = 150.0;
    const padY = 120.0;
    final cellW = (worldWidth - padX * 2) / cols;
    final cellH = (worldHeight - padY * 2) / rows;
    const center = Offset(worldWidth / 2, worldHeight / 2);

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final px = padX +
            (c + 0.5) * cellW +
            rng.rangeDouble(-cellW * 0.28, cellW * 0.28);
        final py = padY +
            (r + 0.5) * cellH +
            rng.rangeDouble(-cellH * 0.28, cellH * 0.28);
        final nx = (px - center.dx) / (worldWidth * 0.45);
        final ny = (py - center.dy) / (worldHeight * 0.45);
        final radial = sqrt(nx * nx + ny * ny);
        if (radial < 1.08 || rng.chance(0.20)) {
          sites.add(Offset(px, py));
        }
      }
    }
    return sites;
  }

  static List<Offset> _performLloydRelaxation(
    List<Offset> sites, {
    required int iterations,
  }) {
    var current = List<Offset>.from(sites);
    for (var iter = 0; iter < iterations; iter++) {
      final next = <Offset>[];
      for (var i = 0; i < current.length; i++) {
        var poly = _boundingBox();
        for (var j = 0; j < current.length; j++) {
          if (i == j) continue;
          poly = _clipHalfPlane(poly, current[i], current[j]);
        }
        if (poly.isEmpty) {
          next.add(current[i]);
        } else {
          final cx = poly.fold<double>(0, (s, p) => s + p.dx) / poly.length;
          final cy = poly.fold<double>(0, (s, p) => s + p.dy) / poly.length;
          next.add(
            Offset(cx.clamp(110, worldWidth - 110), cy.clamp(95, worldHeight - 95)),
          );
        }
      }
      current = next;
    }
    return current;
  }

  static List<Offset> _boundingBox() => const [
        Offset(70, 55),
        Offset(worldWidth - 70, 55),
        Offset(worldWidth - 70, worldHeight - 55),
        Offset(70, worldHeight - 55),
      ];

  static List<Offset> _clipHalfPlane(
    List<Offset> poly,
    Offset site,
    Offset other,
  ) {
    if (poly.isEmpty) return poly;
    final mid = Offset((site.dx + other.dx) / 2, (site.dy + other.dy) / 2);
    final normal = Offset(other.dx - site.dx, other.dy - site.dy);

    double signedDist(Offset p) =>
        (p.dx - mid.dx) * normal.dx + (p.dy - mid.dy) * normal.dy;

    final out = <Offset>[];
    for (var i = 0; i < poly.length; i++) {
      final a = poly[i];
      final b = poly[(i + 1) % poly.length];
      final da = signedDist(a);
      final db = signedDist(b);
      final aIn = da <= 0;
      final bIn = db <= 0;

      if (aIn && bIn) {
        out.add(b);
      } else if (aIn && !bIn) {
        final t = da / (da - db);
        out.add(Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t));
      } else if (!aIn && bIn) {
        final t = da / (da - db);
        out.add(Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t));
        out.add(b);
      }
    }
    return out;
  }

  static List<Offset> _insetAndNoise(
    List<Offset> poly,
    Offset center,
    SeededRng rng,
  ) {
    if (poly.length < 3) return poly;
    return poly.map((p) {
      final dx = p.dx - center.dx;
      final dy = p.dy - center.dy;
      final factor = 0.94 + rng.rangeDouble(-0.025, 0.025);
      return Offset(center.dx + dx * factor, center.dy + dy * factor);
    }).toList();
  }

  static bool _polygonsNear(List<Offset> a, List<Offset> b, double threshold) {
    for (final pa in a) {
      for (final pb in b) {
        if ((pa - pb).distance <= threshold) return true;
      }
    }
    return false;
  }

  static Biome _pickBiome(Offset point, SeededRng rng) {
    final nx = (point.dx - worldWidth / 2).abs() / (worldWidth / 2);
    final ny = (point.dy - worldHeight / 2).abs() / (worldHeight / 2);
    if (nx > 0.68 || ny > 0.68) return Biome.coast;
    if (point.dy < worldHeight * 0.34 && rng.chance(0.55)) return Biome.highland;
    if (point.dy > worldHeight * 0.68 && rng.chance(0.45)) return Biome.desert;
    return rng.chance(0.5) ? Biome.plains : Biome.forest;
  }
}
