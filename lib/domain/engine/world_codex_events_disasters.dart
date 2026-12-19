/// v13.0 Codex Part 3 — 10 Realm Disasters & 14 Era-Tagged Historical Sparks
/// (24 entries; combined v13.0 codex = 110 structured grand strategy entries).
class RealmDisasterSpec {
  const RealmDisasterSpec({
    required this.id,
    required this.name,
    required this.trigger,
    required this.penalty,
    required this.endCondition,
  });

  final String id;
  final String name;
  final String trigger;
  final String penalty;
  final String endCondition;
}

class EraEventSpark {
  const EraEventSpark({
    required this.id,
    required this.eraIndex,
    required this.title,
    required this.hook,
  });

  final String id;
  final int eraIndex;
  final String title;
  final String hook;
}

class WorldCodexEventsDisasters {
  const WorldCodexEventsDisasters._();

  // 10 Realm Disasters
  static const List<RealmDisasterSpec> disasters = [
    RealmDisasterSpec(id: 'great_famine', name: 'The Great Famine', trigger: 'Grain remains at 0 for 30+ days', penalty: '+10 unrest & -15% manpower recovery', endCondition: 'Restore Grain above 120'),
    RealmDisasterSpec(id: 'succession_crisis', name: 'War of Succession', trigger: 'Ruler dies with young/disputed heir', penalty: 'Noble factions push revolt risk higher', endCondition: 'Hold Prestige >= 150 or crush rebels'),
    RealmDisasterSpec(id: 'barons_revolt', name: 'League of Discontented Barons', trigger: 'Avg unrest exceeds 60% for 60 days', penalty: '-20% tax income until pacified', endCondition: 'Drop Avg unrest below 35%'),
    RealmDisasterSpec(id: 'guild_strike', name: 'Merchant Guild Strike', trigger: 'Harsh taxes sustained 4+ months', penalty: '-30% trade node efficiency', endCondition: 'Set taxes to Balanced or Low'),
    RealmDisasterSpec(id: 'black_fever', name: 'The Black Harbor Fever', trigger: 'Random maritime outbreak', penalty: '-8% province population growth', endCondition: 'Build Aqueduct or wait 180 days'),
    RealmDisasterSpec(id: 'empty_treasury', name: 'Crown Insolvency', trigger: 'Gold hits 0 with negative monthly net', penalty: '-25% army morale & mercenary desertion', endCondition: 'Reach positive gold net & 100g reserve'),
    RealmDisasterSpec(id: 'border_incursion', name: 'Marcher Warlord Raid', trigger: 'Weak border garrison during Era I–II', penalty: 'Random frontier province loses gold yield', endCondition: 'Raise Fort Level >= 2 or station army'),
    RealmDisasterSpec(id: 'religious_schism', name: 'Ashen Schism', trigger: 'Low Prestige & high unrest during Era II+', penalty: '+6 unrest in shrine provinces', endCondition: 'Hold Royal Banquet or enact Imperial Law'),
    RealmDisasterSpec(id: 'peasant_war', name: 'Peasants’ Revolt', trigger: 'Famine + Harsh Tax combined', penalty: 'Widespread levy desertion', endCondition: 'Grant Amnesty & rebuild grain reserves'),
    RealmDisasterSpec(id: 'winter_siege', name: 'The Long Frost', trigger: 'Winter season during active war', penalty: 'Double army grain consumption in field', endCondition: 'Survive until Spring thaw'),
  ];

  // 14 Era-Tagged Historical Event Sparks
  static const List<EraEventSpark> eventSparks = [
    EraEventSpark(id: 'ev_e1_1', eraIndex: 0, title: 'Shattered Banner Oath', hook: 'Old captains swear fealty to the new crown.'),
    EraEventSpark(id: 'ev_e1_2', eraIndex: 0, title: 'Iron Vein Discovered', hook: 'Miners strike rich iron in the northern hills.'),
    EraEventSpark(id: 'ev_e1_3', eraIndex: 0, title: 'Wandering Cartographer', hook: 'Offers detailed coastal charts for 40 gold.'),
    EraEventSpark(id: 'ev_e1_4', eraIndex: 0, title: 'Bandit King of the Pass', hook: 'Disrupts early trade between neighboring valleys.'),
    EraEventSpark(id: 'ev_e2_1', eraIndex: 1, title: 'Charter of the Silver Mint', hook: 'Merchants lobby to standardize coinage weights.'),
    EraEventSpark(id: 'ev_e2_2', eraIndex: 1, title: 'Master Mason’s Guild', hook: 'Lowers stone fort construction time across the realm.'),
    EraEventSpark(id: 'ev_e2_3', eraIndex: 1, title: 'Bridge Toll Standoff', hook: 'Two barons dispute who collects river crossing dues.'),
    EraEventSpark(id: 'ev_e2_4', eraIndex: 1, title: 'Diplomatic Envoy’s Secret', hook: 'Intercepted cipher hints at a rival coalition.'),
    EraEventSpark(id: 'ev_e3_1', eraIndex: 2, title: 'Grand Silk Fair', hook: 'Draws foreign traders to your richest trade node.'),
    EraEventSpark(id: 'ev_e3_2', eraIndex: 2, title: 'Order of the Ashen Lance', hook: 'Elite heavy knights offer sworn service.'),
    EraEventSpark(id: 'ev_e3_3', eraIndex: 2, title: 'Shadow Chancellery Leak', hook: 'An unknown spy offers names inside your court.'),
    EraEventSpark(id: 'ev_e4_1', eraIndex: 3, title: 'Foundry of the Bombard', hook: 'Early bronze cannons reshape medieval sieges.'),
    EraEventSpark(id: 'ev_e4_2', eraIndex: 3, title: 'Congress of Sovereigns', hook: 'Great powers gather to redraw the continent borders.'),
    EraEventSpark(id: 'ev_e4_3', eraIndex: 3, title: 'Codex of the High Throne', hook: 'Immortalizes your dynasty laws for centuries.'),
  ];
}
