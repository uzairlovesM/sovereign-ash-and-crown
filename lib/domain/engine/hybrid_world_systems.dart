import 'dart:collection';
import 'dart:math';

import '../../core/rng/seeded_rng.dart';
import '../models/game_state.dart';
import '../models/kingdom.dart';
import '../models/province.dart';
import '../models/ruler.dart';

// 1. VASSAL FEUDALISM ENGINE
class VassalPact {
  const VassalPact({
    required this.overlordId,
    required this.vassalId,
    required this.tributeRate, // 0.05..0.35
    required this.levyShare, // 0.10..0.40
    required this.libertyDesire, // 0..100
  });

  final String overlordId;
  final String vassalId;
  final double tributeRate;
  final double levyShare;
  final int libertyDesire;

  bool get mayRebel => libertyDesire >= 75;

  VassalPact copyWith({
    double? tributeRate,
    double? levyShare,
    int? libertyDesire,
  }) =>
      VassalPact(
        overlordId: overlordId,
        vassalId: vassalId,
        tributeRate: (tributeRate ?? this.tributeRate).clamp(0.05, 0.35),
        levyShare: (levyShare ?? this.levyShare).clamp(0.10, 0.40),
        libertyDesire: (libertyDesire ?? this.libertyDesire).clamp(0, 100),
      );
}

class VassalSystem {
  const VassalSystem._();

  static int tributeGold(GameState state, VassalPact pact) =>
      (state.goldIncomeFor(pact.vassalId) * pact.tributeRate).round();

  static int levyTroops(GameState state, VassalPact pact) {
    final vassal = state.kingdoms.firstWhere(
      (k) => k.id == pact.vassalId,
      orElse: () => state.playerKingdom,
    );
    return (vassal.manpower * pact.levyShare).round();
  }

  static VassalPact advanceTurn(GameState state, VassalPact pact) {
    final overlordProvs = state.provincesOwnedBy(pact.overlordId).length;
    final vassalProvs = state.provincesOwnedBy(pact.vassalId).length;
    var desire = pact.libertyDesire;
    if (vassalProvs >= overlordProvs) desire += 6;
    if (pact.tributeRate >= 0.25) desire += 4;
    if (pact.tributeRate <= 0.10) desire -= 3;
    if (overlordProvs >= vassalProvs * 3) desire -= 2;
    return pact.copyWith(libertyDesire: desire);
  }
}

// 2. DYNAMIC MARKET & INFLATION ECONOMY
enum MarketGood {
  gold('Gold Bullion', 100),
  grain('Grain Bushels', 18),
  iron('Iron Ingots', 42),
  timber('Oak Timber', 26),
  silk('Eastern Silk', 78);

  const MarketGood(this.label, this.basePrice);
  final String label;
  final int basePrice;
}

class GlobalMarketState {
  const GlobalMarketState({
    required this.prices,
    required this.inflationRate, // 0.0..0.50
  });

  final Map<MarketGood, double> prices;
  final double inflationRate;

  factory GlobalMarketState.initial() => GlobalMarketState(
        prices: {for (final g in MarketGood.values) g: g.basePrice.toDouble()},
        inflationRate: 0.0,
      );

  double priceOf(MarketGood good) => prices[good] ?? good.basePrice.toDouble();
}

class MarketEngine {
  const MarketEngine._();

  static GlobalMarketState advanceTurn(GameState state, GlobalMarketState m) {
    final warCount = state.wars.length;
    final famineCount = state.kingdoms.where((k) => k.grain <= 15).length;
    final totalGold =
        state.kingdoms.fold<int>(0, (s, k) => s + k.treasury);
    final avgGold = state.kingdoms.isEmpty ? 0 : totalGold / state.kingdoms.length;

    final inflation =
        ((avgGold - 350) / 4500.0).clamp(0.0, 0.35);
    final nextPrices = <MarketGood, double>{};

    for (final g in MarketGood.values) {
      var target = g.basePrice * (1.0 + inflation);
      if (g == MarketGood.iron) target *= 1.0 + warCount * 0.14;
      if (g == MarketGood.timber) target *= 1.0 + warCount * 0.06;
      if (g == MarketGood.grain) {
        target *= 1.0 + famineCount * 0.22;
        if (state.season == 'Winter') target *= 1.25;
        if (state.season == 'Summer') target *= 0.85;
      }
      if (g == MarketGood.silk && warCount >= 3) target *= 1.18;

      final current = m.priceOf(g);
      nextPrices[g] = current + (target - current) * 0.35;
    }

    return GlobalMarketState(
      prices: nextPrices,
      inflationRate: inflation,
    );
  }
}

// 3. MULTI-PHASE SIEGE ENGINEERING
enum SiegePhase { encirclement, breaching, assaultReady, fallen }

class ActiveSiege {
  const ActiveSiege({
    required this.provinceId,
    required this.attackerId,
    required this.progress, // 0..100
    required this.garrisonRemaining, // 0..1000
    required this.hasTrebuchets,
  });

  final int provinceId;
  final String attackerId;
  final int progress;
  final int garrisonRemaining;
  final bool hasTrebuchets;

  SiegePhase get phase {
    if (progress >= 100 || garrisonRemaining <= 0) return SiegePhase.fallen;
    if (progress >= 72) return SiegePhase.assaultReady;
    if (progress >= 35) return SiegePhase.breaching;
    return SiegePhase.encirclement;
  }
}

class SiegeEngine {
  const SiegeEngine._();

  static ActiveSiege advanceSiege(Province province, ActiveSiege siege) {
    final fortResist = province.fortLevel * 4;
    final siegePower = (siege.hasTrebuchets ? 24 : 14) - fortResist;
    final gain = max(4, siegePower);
    final attrition = siege.hasTrebuchets ? 95 : 55;
    return ActiveSiege(
      provinceId: siege.provinceId,
      attackerId: siege.attackerId,
      progress: (siege.progress + gain).clamp(0, 100),
      garrisonRemaining: max(0, siege.garrisonRemaining - attrition),
      hasTrebuchets: siege.hasTrebuchets,
    );
  }
}

// 4. DYNASTY BLOODLINE GENETICS
enum BloodlineTrait {
  genius('Genius', 3, 3, 2),
  strategist('Strategist', 0, 4, 0),
  charismatic('Charismatic', 1, 0, 4),
  steward('Master Steward', 4, 0, 0),
  cruel('Cruel', -1, 2, -3),
  sickly('Sickly', -2, -2, -1);

  const BloodlineTrait(this.label, this.ecoMod, this.warMod, this.dipMod);
  final String label;
  final int ecoMod;
  final int warMod;
  final int dipMod;
}

class BloodlineEngine {
  const BloodlineEngine._();

  static BloodlineTrait inheritTrait(
    BloodlineTrait parentA,
    BloodlineTrait parentB,
    int seed,
  ) {
    final rng = SeededRng(seed);
    final roll = rng.rangeInt(0, 99);
    if (roll < 42) return parentA;
    if (roll < 84) return parentB;
    return rng.pick(BloodlineTrait.values);
  }

  static Ruler applyTraitToRuler(Ruler ruler, BloodlineTrait trait) {
    return ruler.copyWith(
      economy: (ruler.economy + trait.ecoMod).clamp(1, 20),
      war: (ruler.war + trait.warMod).clamp(1, 20),
      diplomacy: (ruler.diplomacy + trait.dipMod).clamp(1, 20),
      traits: {...ruler.traits, trait.label}.toList(),
    );
  }
}

// 5. CULTURE, FAITH & SCHISM ENGINE
enum RealmFaith { solarCrown, ironAncestors, oceanWardens, ashKeepers }

class ProvinceCultureState {
  const ProvinceCultureState({
    required this.provinceId,
    required this.faith,
    required this.assimilationPercent, // 0..100
  });

  final int provinceId;
  final RealmFaith faith;
  final int assimilationPercent;

  bool get isAssimilated => assimilationPercent >= 100;
  int get unrestModifier => isAssimilated ? -2 : (assimilationPercent < 40 ? 6 : 2);
}

class CulturalEngine {
  const CulturalEngine._();

  static ProvinceCultureState advanceAssimilation(
    ProvinceCultureState current, {
    required bool tolerantPolicy,
  }) {
    final gain = tolerantPolicy ? 3 : 7;
    return ProvinceCultureState(
      provinceId: current.provinceId,
      faith: current.faith,
      assimilationPercent: (current.assimilationPercent + gain).clamp(0, 100),
    );
  }
}

// 6. AI PERSONALITY EVOLUTION
class PersonalityEvolutionEngine {
  const PersonalityEvolutionEngine._();

  static AiPersonality evolveAfterCampaign({
    required AiPersonality current,
    required int warsWon,
    required int warsLost,
    required int treasury,
  }) {
    if (warsLost >= 2) return AiPersonality.paranoid;
    if (warsWon >= 3 && current != AiPersonality.honorable) {
      return AiPersonality.expansionist;
    }
    if (treasury >= 900 && warsLost == 0) return AiPersonality.greedy;
    return current;
  }
}

// 7. SUPPLY LINE LOGISTICS (GRAPH BFS)
class SupplyLineReport {
  const SupplyLineReport({
    required this.provinceId,
    required this.isConnectedToCapital,
    required this.hopDistance,
    required this.attritionPerTurn,
  });

  final int provinceId;
  final bool isConnectedToCapital;
  final int hopDistance;
  final int attritionPerTurn;
}

class SupplyEngine {
  const SupplyEngine._();

  static SupplyLineReport checkSupply(GameState state, int targetProvinceId) {
    final byId = <int, Province>{for (final p in state.provinces) p.id: p};
    final target = byId[targetProvinceId];
    if (target == null) {
      return SupplyLineReport(
        provinceId: targetProvinceId,
        isConnectedToCapital: false,
        hopDistance: -1,
        attritionPerTurn: 120,
      );
    }
    final ownerId = target.ownerId;
    final capitals = state.provinces
        .where((p) => p.ownerId == ownerId && p.isCapital)
        .map((p) => p.id)
        .toSet();
    if (capitals.isEmpty || capitals.contains(targetProvinceId)) {
      return SupplyLineReport(
        provinceId: targetProvinceId,
        isConnectedToCapital: true,
        hopDistance: 0,
        attritionPerTurn: 0,
      );
    }

    final visited = <int>{targetProvinceId};
    final queue = Queue<(int, int)>()..add((targetProvinceId, 0));
    while (queue.isNotEmpty) {
      final (id, dist) = queue.removeFirst();
      final p = byId[id];
      if (p == null) continue;
      for (final nid in p.neighborIds) {
        if (visited.contains(nid)) continue;
        final np = byId[nid];
        if (np == null || np.ownerId != ownerId) continue;
        if (capitals.contains(nid)) {
          return SupplyLineReport(
            provinceId: targetProvinceId,
            isConnectedToCapital: true,
            hopDistance: dist + 1,
            attritionPerTurn: max(0, (dist - 3) * 12),
          );
        }
        visited.add(nid);
        queue.add((nid, dist + 1));
      }
    }

    return SupplyLineReport(
      provinceId: targetProvinceId,
      isConnectedToCapital: false,
      hopDistance: -1,
      attritionPerTurn: 95,
    );
  }
}

// 8. WORLD CHRONICLE TIMELAPSE SNAPSHOTTER
class TimelapseFrame {
  const TimelapseFrame({
    required this.turn,
    required this.year,
    required this.ownerByProvinceId,
  });

  final int turn;
  final int year;
  final Map<int, String> ownerByProvinceId;
}

class TimelapseEngine {
  const TimelapseEngine._();

  static TimelapseFrame capture(GameState state) => TimelapseFrame(
        turn: state.turn,
        year: state.year,
        ownerByProvinceId: {
          for (final p in state.provinces) p.id: p.ownerId,
        },
      );
}
