import '../models/game_state.dart';
import '../models/province.dart';
import 'hybrid_world_systems.dart';

/// Complete snapshot of all living v17 hybrid world systems advancing each turn.
class HybridWorldSnapshot {
  const HybridWorldSnapshot({
    required this.market,
    required this.sieges,
    required this.timelapse,
    required this.cutOffProvinceIds,
    required this.vassals,
    required this.cultures,
  });

  final GlobalMarketState market;
  final List<ActiveSiege> sieges;
  final List<TimelapseFrame> timelapse;
  final Set<int> cutOffProvinceIds;
  final List<VassalPact> vassals;
  final Map<int, ProvinceCultureState> cultures;

  factory HybridWorldSnapshot.initial(GameState state) => HybridWorldSnapshot(
        market: GlobalMarketState.initial(),
        sieges: const [],
        timelapse: [TimelapseEngine.capture(state)],
        cutOffProvinceIds: const {},
        vassals: const [],
        cultures: {
          for (final p in state.provinces)
            p.id: ProvinceCultureState(
              provinceId: p.id,
              faith: RealmFaith.values[p.id % RealmFaith.values.length],
              assimilationPercent: p.isCapital ? 100 : 65,
            ),
        },
      );
}

/// Pure deterministic tick runner connecting [MarketEngine], [SiegeEngine],
/// [SupplyEngine], [VassalSystem], [CulturalEngine], and [TimelapseEngine].
class HybridWorldTickEngine {
  const HybridWorldTickEngine._();

  static final Map<int, HybridWorldSnapshot> _cacheBySeed =
      <int, HybridWorldSnapshot>{};

  static HybridWorldSnapshot snapshotFor(GameState state) {
    return _cacheBySeed.putIfAbsent(
      state.seed,
      () => HybridWorldSnapshot.initial(state),
    );
  }

  static void resetSeed(int seed) {
    _cacheBySeed.remove(seed);
  }

  /// Advances every hybrid world system by 1 turn and returns the updated snapshot.
  static HybridWorldSnapshot advanceTurn(
    GameState state, {
    HybridWorldSnapshot? previous,
    bool tolerantCulturePolicy = true,
  }) {
    final prev = previous ?? snapshotFor(state);
    final byId = <int, Province>{for (final p in state.provinces) p.id: p};

    // 1. Dynamic global market & inflation
    final nextMarket = MarketEngine.advanceTurn(state, prev.market);

    // 2. Sync & advance multi-phase sieges for every active war target province
    final existingByProv = <int, ActiveSiege>{
      for (final s in prev.sieges) s.provinceId: s,
    };
    final nextSieges = <ActiveSiege>[];
    for (final w in state.wars) {
      final prov = byId[w.targetProvinceId];
      if (prov == null) continue;
      final current = existingByProv[prov.id] ??
          ActiveSiege(
            provinceId: prov.id,
            attackerId: w.attackerId,
            progress: 0,
            garrisonRemaining: 350 + prov.fortLevel * 180,
            hasTrebuchets: state.turn >= 18,
          );
      nextSieges.add(SiegeEngine.advanceSiege(prov, current));
    }

    // 3. Graph BFS supply check for all provinces
    final cutOff = <int>{};
    for (final p in state.provinces) {
      final report = SupplyEngine.checkSupply(state, p.id);
      if (!report.isConnectedToCapital) {
        cutOff.add(p.id);
      }
    }

    // 4. Vassal feudalism liberty desire drift
    final nextVassals =
        prev.vassals.map((v) => VassalSystem.advanceTurn(state, v)).toList();

    // 5. Culture & faith assimilation progress
    final nextCultures = <int, ProvinceCultureState>{};
    for (final p in state.provinces) {
      final existing = prev.cultures[p.id] ??
          ProvinceCultureState(
            provinceId: p.id,
            faith: RealmFaith.values[p.id % RealmFaith.values.length],
            assimilationPercent: 60,
          );
      nextCultures[p.id] = CulturalEngine.advanceAssimilation(
        existing,
        tolerantPolicy: tolerantCulturePolicy,
      );
    }

    // 6. Record timelapse border snapshot (capped at last 120 turns for low RAM)
    final nextFrames = [...prev.timelapse, TimelapseEngine.capture(state)];
    final trimmedFrames = nextFrames.length > 120
        ? nextFrames.sublist(nextFrames.length - 120)
        : nextFrames;

    final result = HybridWorldSnapshot(
      market: nextMarket,
      sieges: nextSieges,
      timelapse: trimmedFrames,
      cutOffProvinceIds: cutOff,
      vassals: nextVassals,
      cultures: nextCultures,
    );
    _cacheBySeed[state.seed] = result;
    return result;
  }
}
