import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/persistence/verified_save_store.dart';
import '../../domain/engine/grand_ai_and_math.dart';
import 'game_controller.dart';

class GrandEra {
  const GrandEra({
    required this.index,
    required this.name,
    required this.reqTechCount,
    required this.reqYear,
    required this.bonus,
    required this.unlocks,
  });

  final int index;
  final String name;
  final int reqTechCount;
  final int reqYear;
  final String bonus;
  final String unlocks;
}

class GrandSystemsState {
  const GrandSystemsState({
    required this.totalDays,
    required this.speed, // 0=paused, 1=1x, 2=2x, 5=5x
    required this.unlockedTech,
    required this.researchProgress,
    required this.armies,
    required this.eraIndex,
    required this.lastSaveStatus,
    this.activeTechId,
  });

  final int totalDays;
  final int speed;
  final Set<String> unlockedTech;
  final String? activeTechId;
  final double researchProgress;
  final List<ArmyUnit> armies;
  final int eraIndex;
  final String? lastSaveStatus;

  GameClock get clock => GameClock(totalDays);
  GrandEra get era => GrandSystemsController.eras[eraIndex];

  GrandSystemsState copyWith({
    int? totalDays,
    int? speed,
    Set<String>? unlockedTech,
    String? activeTechId,
    bool clearActiveTech = false,
    double? researchProgress,
    List<ArmyUnit>? armies,
    int? eraIndex,
    String? lastSaveStatus,
  }) {
    return GrandSystemsState(
      totalDays: totalDays ?? this.totalDays,
      speed: speed ?? this.speed,
      unlockedTech: unlockedTech ?? this.unlockedTech,
      activeTechId:
          clearActiveTech ? null : (activeTechId ?? this.activeTechId),
      researchProgress: researchProgress ?? this.researchProgress,
      armies: armies ?? this.armies,
      eraIndex: eraIndex ?? this.eraIndex,
      lastSaveStatus: lastSaveStatus ?? this.lastSaveStatus,
    );
  }
}

final grandSystemsProvider =
    NotifierProvider<GrandSystemsController, GrandSystemsState>(
  GrandSystemsController.new,
);

/// Manages the interconnected v12 simulation layer:
/// - Real Daily Clock (1s = 1 day at 1x speed)
/// - Era Progression (requires real techs + years)
/// - Prerequisite-gated Research Tree with live progress
/// - Multiple Independent Armies (recruit, march, disband, upkeep)
/// - Verified SHA-256 external storage saves (Android/data/<pkg>/files/saves/)
class GrandSystemsController extends Notifier<GrandSystemsState> {
  static const List<GrandEra> eras = [
    GrandEra(
      index: 0,
      name: 'Era I: Age of Scattered Crowns',
      reqTechCount: 0,
      reqYear: 1142,
      bonus: 'Baseline feudal levies & dirt roads.',
      unlocks: 'Tier 1 Techs • Basic Forts • Local Levies',
    ),
    GrandEra(
      index: 1,
      name: 'Era II: Age of Stone & Coin',
      reqTechCount: 2,
      reqYear: 1144,
      bonus: '+10% tax efficiency & resilient forts.',
      unlocks: 'Tier 2 Techs • Stone Masonry • 2nd Army Slot',
    ),
    GrandEra(
      index: 2,
      name: 'Era III: Age of Guilds & Steel',
      reqTechCount: 5,
      reqYear: 1148,
      bonus: '+20% trade caravan income & shock cavalry.',
      unlocks: 'Tier 3 Techs • Heavy Cavalry • Shadow Chancellery',
    ),
    GrandEra(
      index: 3,
      name: 'Era IV: Imperial Sovereign Era',
      reqTechCount: 8,
      reqYear: 1154,
      bonus: '+25% morale recovery & global prestige.',
      unlocks: 'Tier 4 Techs • Standing Corps • Imperial Law',
    ),
  ];

  @override
  GrandSystemsState build() {
    final game = ref.read(gameControllerProvider);
    final capital = game.provinces.firstWhere(
      (p) => p.ownerId == game.playerKingdomId && p.isCapital,
      orElse: () => game.provinces.first,
    );
    return GrandSystemsState(
      totalDays: 0,
      speed: 0,
      unlockedTech: const {},
      activeTechId: null,
      researchProgress: 0,
      armies: [
        ArmyUnit(
          id: 'army_1',
          name: '1st Royal Vanguard',
          ownerId: game.playerKingdomId,
          provinceId: capital.id,
          troops: 650,
          morale: 85,
          commanderWar: game.playerRuler.war,
        ),
      ],
      eraIndex: 0,
      lastSaveStatus: null,
    );
  }

  void setSpeed(int speed) {
    state = state.copyWith(speed: speed);
  }

  void startResearch(String techId) {
    final node = ResearchTree.nodes.firstWhere((n) => n.id == techId);
    if (!ResearchTree.canResearch(node, state.unlockedTech)) return;
    state = state.copyWith(activeTechId: techId, researchProgress: 0);
  }

  /// Advances the real daily clock by [days] (1s = 1 day at 1x speed).
  void tickDays(int days) {
    final game = ref.read(gameControllerProvider);
    final ledger = EconomyMath.computeMonthlyLedger(
      state: game,
      kingdom: game.playerKingdom,
      ruler: game.playerRuler,
      armies: state.armies,
      unlockedTech: state.unlockedTech,
    );

    final nextDays = state.totalDays + days;
    var progress = state.researchProgress;
    var activeId = state.activeTechId;
    final unlocked = Set<String>.from(state.unlockedTech);

    // Accumulate real daily research points
    if (activeId != null) {
      final node = ResearchTree.nodes.firstWhere((n) => n.id == activeId);
      progress += ledger.dailyResearch * days;
      if (progress >= node.researchCost) {
        unlocked.add(node.id);
        activeId = null;
        progress = 0;
      }
    }

    // Recover army morale gently every day
    final updatedArmies = state.armies
        .map((a) => a.copyWith(morale: (a.morale + (days > 0 ? 1 : 0)).clamp(0, 100)))
        .toList();

    // Check Era advancement eligibility automatically
    final currentYear = GameClock(nextDays).year;
    var nextEra = state.eraIndex;
    for (final era in eras) {
      if (era.index > nextEra &&
          unlocked.length >= era.reqTechCount &&
          currentYear >= era.reqYear) {
        nextEra = era.index;
      }
    }

    // Trigger underlying turn economy settlement at month end (every 30 days)
    final prevMonth = state.totalDays ~/ 30;
    final nextMonth = nextDays ~/ 30;
    if (nextMonth > prevMonth) {
      ref.read(gameControllerProvider.notifier).endTurn();
    }

    state = state.copyWith(
      totalDays: nextDays,
      unlockedTech: unlocked,
      activeTechId: activeId,
      clearActiveTech: activeId == null,
      researchProgress: progress,
      armies: updatedArmies,
      eraIndex: nextEra,
    );
  }

  void recruitArmy(int provinceId, int troops) {
    final game = ref.read(gameControllerProvider);
    final nextNum = state.armies.length + 1;
    final newArmy = ArmyUnit(
      id: 'army_${state.totalDays}_$nextNum',
      name: '${nextNum}th Royal Host',
      ownerId: game.playerKingdomId,
      provinceId: provinceId,
      troops: troops,
      morale: 75,
      commanderWar: game.playerRuler.war,
    );
    state = state.copyWith(armies: [...state.armies, newArmy]);
  }

  void moveArmy(String armyId, int targetProvinceId) {
    final armies = state.armies
        .map(
          (a) => a.id == armyId ? a.copyWith(provinceId: targetProvinceId) : a,
        )
        .toList();
    state = state.copyWith(armies: armies);
  }

  void disbandArmy(String armyId) {
    final armies = state.armies.where((a) => a.id != armyId).toList();
    state = state.copyWith(armies: armies);
  }

  Future<String> saveVerifiedSlot(String slotId) async {
    final game = ref.read(gameControllerProvider);
    try {
      final path = await VerifiedSaveStore.instance
          .saveVerified(game, slotId: slotId);
      final msg = 'SHA-256 Verified Save → $path';
      state = state.copyWith(lastSaveStatus: msg);
      return msg;
    } catch (e) {
      final msg = 'Save failed: $e';
      state = state.copyWith(lastSaveStatus: msg);
      return msg;
    }
  }

  Future<String> loadVerifiedSlot(String slotId) async {
    final res = await VerifiedSaveStore.instance.loadVerified(slotId: slotId);
    if (res.signatureValid && res.state != null) {
      final msg = 'SHA-256 Signature VALID • Loaded $slotId';
      state = state.copyWith(lastSaveStatus: msg);
      return msg;
    }
    final msg = res.error ?? 'Load failed.';
    state = state.copyWith(lastSaveStatus: msg);
    return msg;
  }
}
