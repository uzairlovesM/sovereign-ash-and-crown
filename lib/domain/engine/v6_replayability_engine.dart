import '../../core/rng/seeded_rng.dart';
import '../models/game_state.dart';

/// v6.0 Endless Replayability Engine (inspired by Old World & EU4 meta-campaigns).
/// Every player and every world seed receives a unique combination of:
/// - 8 World Mutators (2 active per seed)
/// - 6 Starting Scenarios (1 active per seed)
/// - 12 Tiered Dynamic Ambitions (3 drawn per campaign state)
/// - 8 Kingdom Doctrines (unique playstyle identity)
/// - 10 Emergent Event Hooks (state-driven narrative arcs)
/// - 6 Rival AI Agendas
/// - 4 Campaign Difficulty Modes
/// Total: 54 procedural replayability elements.
class WorldMutator {
  const WorldMutator({
    required this.id,
    required this.name,
    required this.effect,
    required this.tag,
  });

  final String id;
  final String name;
  final String effect;
  final String tag;
}

class StartingScenario {
  const StartingScenario({
    required this.id,
    required this.name,
    required this.premise,
    required this.challenge,
  });

  final String id;
  final String name;
  final String premise;
  final String challenge;
}

class DynamicAmbition {
  const DynamicAmbition({
    required this.id,
    required this.tier,
    required this.title,
    required this.goalText,
    required this.legitimacyReward,
  });

  final String id;
  final int tier;
  final String title;
  final String goalText;
  final int legitimacyReward;
}

class KingdomDoctrine {
  const KingdomDoctrine({
    required this.id,
    required this.name,
    required this.bonus,
  });

  final String id;
  final String name;
  final String bonus;
}

class EmergentHook {
  const EmergentHook({
    required this.id,
    required this.title,
    required this.triggerHint,
    required this.outcome,
  });

  final String id;
  final String title;
  final String triggerHint;
  final String outcome;
}

class CampaignProfile {
  const CampaignProfile({
    required this.seed,
    required this.scenario,
    required this.doctrine,
    required this.mutators,
    required this.ambitions,
    required this.rivalAgendas,
  });

  final int seed;
  final StartingScenario scenario;
  final KingdomDoctrine doctrine;
  final List<WorldMutator> mutators;
  final List<DynamicAmbition> ambitions;
  final List<String> rivalAgendas;
}

enum CampaignDifficulty {
  chronicler('Chronicler', 'Forgiving unrest & generous harvests'),
  sovereign('Sovereign', 'Balanced classic grand strategy'),
  tyrant('Tyrant', 'Aggressive rivals & harsh winters'),
  ironman('Ironman Legend', 'One destiny, maximum prestige bonus');

  const CampaignDifficulty(this.label, this.summary);
  final String label;
  final String summary;
}

class V6ReplayabilityEngine {
  const V6ReplayabilityEngine._();

  // 8 World Mutators
  static const List<WorldMutator> mutators = [
    WorldMutator(id: 'endless_winter', name: 'Endless Winter', effect: 'Grain yields fluctuate violently.', tag: 'CLIMATE'),
    WorldMutator(id: 'silk_boom', name: 'Golden Silk Boom', effect: 'Trade treaties generate bonus wealth.', tag: 'ECONOMY'),
    WorldMutator(id: 'warlord_frenzy', name: 'Warlord Frenzy', effect: 'AI kingdoms declare wars more often.', tag: 'WAR'),
    WorldMutator(id: 'rebellious_barons', name: 'Rebellious Barons', effect: 'Harsh taxes spark faster unrest.', tag: 'REALM'),
    WorldMutator(id: 'age_of_treachery', name: 'Age of Treachery', effect: 'Espionage plots grow sharper and bolder.', tag: 'INTRIGUE'),
    WorldMutator(id: 'bountiful_sun', name: 'Bountiful Harvests', effect: 'Spring & Autumn bring surplus grain.', tag: 'CLIMATE'),
    WorldMutator(id: 'iron_economy', name: 'Iron Economy', effect: 'Forts & armies cost disciplined gold.', tag: 'WAR'),
    WorldMutator(id: 'fragile_truces', name: 'Fragile Truces', effect: 'Diplomacy demands constant prestige.', tag: 'DIPLOMACY'),
  ];

  // 6 Starting Scenarios
  static const List<StartingScenario> scenarios = [
    StartingScenario(id: 'usurper_shadow', name: "Usurper's Shadow", premise: 'You seized the crown amidst whispers of doubt.', challenge: 'Prove legitimacy before rebels rally.'),
    StartingScenario(id: 'empty_vaults', name: 'The Empty Vaults', premise: 'Your predecessor spent the treasury on feasts.', challenge: 'Rebuild gold flow without starving towns.'),
    StartingScenario(id: 'border_crusade', name: 'Frontier Storm', premise: 'Expansionist neighbors test your outer walls.', challenge: 'Fortify early or strike first.'),
    StartingScenario(id: 'merchant_dawn', name: 'Merchant Renaissance', premise: 'Caravans gather beneath your golden banners.', challenge: 'Lead the continent in trade wealth.'),
    StartingScenario(id: 'shattered_council', name: 'Shattered Council', premise: 'Old dukes vie for control of the throne room.', challenge: 'Balance Dread and royal amnesty.'),
    StartingScenario(id: 'quiet_crown', name: 'Calm Before Ash', premise: 'Uneasy peace hangs over six rival realms.', challenge: 'Pick your first alliance wisely.'),
  ];

  // 12 Tiered Dynamic Ambitions (Old World style)
  static const List<DynamicAmbition> ambitions = [
    DynamicAmbition(id: 'hold_6', tier: 1, title: 'Claim the March', goalText: 'Hold 6 or more provinces', legitimacyReward: 25),
    DynamicAmbition(id: 'gold_500', tier: 1, title: 'Full War Chest', goalText: 'Amass 500 gold in treasury', legitimacyReward: 20),
    DynamicAmbition(id: 'first_treaty', tier: 1, title: 'Ink & Seal', goalText: 'Sign at least 1 active treaty', legitimacyReward: 20),
    DynamicAmbition(id: 'prestige_200', tier: 1, title: 'Song of Bards', goalText: 'Reach 200 Prestige', legitimacyReward: 25),
    DynamicAmbition(id: 'hold_8', tier: 2, title: 'Forged Kingdom', goalText: 'Control 8 provinces', legitimacyReward: 40),
    DynamicAmbition(id: 'gold_900', tier: 2, title: 'Golden Sovereign', goalText: 'Amass 900 gold', legitimacyReward: 35),
    DynamicAmbition(id: 'two_treaties', tier: 2, title: 'League of Realms', goalText: 'Hold 2+ active treaties', legitimacyReward: 35),
    DynamicAmbition(id: 'dread_45', tier: 2, title: 'Crown of Fear', goalText: 'Reach 45 Dread', legitimacyReward: 30),
    DynamicAmbition(id: 'survive_12', tier: 2, title: 'Enduring Dynasty', goalText: 'Rule for 12+ seasons', legitimacyReward: 30),
    DynamicAmbition(id: 'hold_11', tier: 3, title: 'Imperial Ascent', goalText: 'Control 11+ provinces', legitimacyReward: 60),
    DynamicAmbition(id: 'gold_1500', tier: 3, title: 'Master of Coin', goalText: 'Reach 1,500 gold', legitimacyReward: 55),
    DynamicAmbition(id: 'three_treaties', tier: 3, title: 'Architect of Peace', goalText: 'Maintain 3+ treaties', legitimacyReward: 55),
  ];

  // 8 Kingdom Doctrines
  static const List<KingdomDoctrine> doctrines = [
    KingdomDoctrine(id: 'iron_hegemony', name: 'Iron Hegemony', bonus: 'Aggressive expansion & siege momentum'),
    KingdomDoctrine(id: 'merchant_league', name: 'Merchant League', bonus: 'Trade treaties & caravan prosperity'),
    KingdomDoctrine(id: 'shadow_order', name: 'Shadow Order', bonus: 'Espionage & court intrigue mastery'),
    KingdomDoctrine(id: 'scholarly_republic', name: 'Scholarly Crown', bonus: 'Learning checks & Royal Laws focus'),
    KingdomDoctrine(id: 'agrarian_heart', name: 'Agrarian Heartland', bonus: 'Resilient granaries & low famine risk'),
    KingdomDoctrine(id: 'maritime_guild', name: 'Maritime Guild', bonus: 'Coastal commerce & port defense'),
    KingdomDoctrine(id: 'feudal_bastion', name: 'Feudal Bastion', bonus: 'Fortified provinces & high loyalty'),
    KingdomDoctrine(id: 'crusader_vanguard', name: 'Ashen Vanguard', bonus: 'Bold flank charges & prestige wars'),
  ];

  // 10 Emergent Story Event Hooks
  static const List<EmergentHook> emergentHooks = [
    EmergentHook(id: 'hook_famine', title: 'Empty Granaries', triggerHint: 'Grain drops low', outcome: 'Triggers rationing crises & unrest.'),
    EmergentHook(id: 'hook_war', title: 'Blood on the Border', triggerHint: 'War declared', outcome: 'Unlocks battlefield decision cards.'),
    EmergentHook(id: 'hook_dread', title: 'Court of Whispers', triggerHint: 'Dread >= 40', outcome: 'Rebels hesitate, rivals grow wary.'),
    EmergentHook(id: 'hook_rich', title: 'Gilded Vaults', triggerHint: 'Gold >= 700', outcome: 'Attract mercenaries & smugglers.'),
    EmergentHook(id: 'hook_peace', title: 'Diplomatic Web', triggerHint: '2+ Treaties', outcome: 'Caravan gold flows across borders.'),
    EmergentHook(id: 'hook_heir', title: 'Coming of Age', triggerHint: 'Heir turns 18', outcome: 'Heir rivals or champions the throne.'),
    EmergentHook(id: 'hook_winter', title: 'Long Frost', triggerHint: 'Winter season', outcome: 'Grain harvest dips, taxes feel sharper.'),
    EmergentHook(id: 'hook_age', title: 'Turning of the Age', triggerHint: 'New Historical Age', outcome: 'Realm enters a fresh strategic era.'),
    EmergentHook(id: 'hook_rebel', title: 'Banner of Defiance', triggerHint: 'Unrest >= 78%', outcome: 'Choose Amnesty or Iron Execution.'),
    EmergentHook(id: 'hook_legacy', title: 'Hall of Sovereigns', triggerHint: 'Succession occurs', outcome: 'Past reign etched into dynasty score.'),
  ];

  // 6 Dynamic Rival AI Agendas
  static const List<String> rivalAgendas = [
    'Border Expansionist',
    'Treasury Hoarder',
    'Cunning Plotter',
    'Treaty Broker',
    'Fortress Builder',
    'Relentless Raider',
  ];

  /// Deterministically crafts a unique campaign pattern for every single seed.
  static CampaignProfile generateProfile(int seed) {
    final rng = SeededRng(seed ^ 0x5A3C9);
    final scenario = rng.pick(scenarios);
    final doctrine = rng.pick(doctrines);

    final poolMut = List<WorldMutator>.from(mutators);
    final pickedMut = <WorldMutator>[];
    for (var i = 0; i < 2 && poolMut.isNotEmpty; i++) {
      final idx = rng.nextInt(poolMut.length);
      pickedMut.add(poolMut.removeAt(idx));
    }

    final poolAmb = List<DynamicAmbition>.from(ambitions);
    final pickedAmb = <DynamicAmbition>[];
    for (var i = 0; i < 3 && poolAmb.isNotEmpty; i++) {
      final idx = rng.nextInt(poolAmb.length);
      pickedAmb.add(poolAmb.removeAt(idx));
    }

    final agendas = List<String>.generate(
      5,
      (_) => rng.pick(rivalAgendas),
    );

    return CampaignProfile(
      seed: seed,
      scenario: scenario,
      doctrine: doctrine,
      mutators: pickedMut,
      ambitions: pickedAmb,
      rivalAgendas: agendas,
    );
  }

  static bool isAmbitionComplete(DynamicAmbition amb, GameState state) {
    final player = state.playerKingdom;
    final owned = state.provincesOwnedBy(player.id).length;
    final treaties = state.treaties.where((t) => t.involves(player.id)).length;
    return switch (amb.id) {
      'hold_6' => owned >= 6,
      'hold_8' => owned >= 8,
      'hold_11' => owned >= 11,
      'gold_500' => player.treasury >= 500,
      'gold_900' => player.treasury >= 900,
      'gold_1500' => player.treasury >= 1500,
      'first_treaty' => treaties >= 1,
      'two_treaties' => treaties >= 2,
      'three_treaties' => treaties >= 3,
      'prestige_200' => player.prestige >= 200,
      'dread_45' => player.dread >= 45,
      'survive_12' => state.turn >= 12,
      _ => false,
    };
  }
}
