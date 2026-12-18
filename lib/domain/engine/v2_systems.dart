import '../models/game_state.dart';
import '../models/ruler.dart';

/// Four interactive map rendering overlays inspired by CK3 / EU4.
enum MapMode {
  political('Political'),
  unrest('Unrest'),
  wealth('Wealth'),
  biomes('Biomes');

  const MapMode(this.label);
  final String label;
}

/// Four Royal Council seats that grant passive realm-wide bonuses.
enum CouncilRole {
  steward('Steward', '+12% Gold Tax / lvl'),
  marshal('Marshal', '+90 Levies / lvl'),
  spymaster('Spymaster', '+10% Espionage / lvl'),
  chancellor('Chancellor', '+4 Relations / lvl');

  const CouncilRole(this.title, this.bonusLabel);
  final String title;
  final String bonusLabel;
}

/// Three-branch Royal Laws / Tech Tree unlocked with Prestige.
class RoyalLaw {
  const RoyalLaw({
    required this.id,
    required this.branch,
    required this.title,
    required this.effect,
    required this.prestigeCost,
  });

  final String id;
  final String branch;
  final String title;
  final String effect;
  final int prestigeCost;
}

class StoryChoice {
  const StoryChoice({
    required this.id,
    required this.label,
    required this.hint,
    required this.goldDelta,
    required this.prestigeDelta,
    required this.unrestDelta,
    required this.dreadDelta,
    this.statCheckLabel,
  });

  final String id;
  final String label;
  final String hint;
  final int goldDelta;
  final int prestigeDelta;
  final int unrestDelta;
  final int dreadDelta;
  final String? statCheckLabel;
}

class StorylineCard {
  const StorylineCard({
    required this.id,
    required this.title,
    required this.body,
    required this.choices,
  });

  final String id;
  final String title;
  final String body;
  final List<StoryChoice> choices;
}

class EspionageOp {
  const EspionageOp({
    required this.id,
    required this.title,
    required this.cost,
    required this.summary,
    required this.baseSuccessChance,
  });

  final String id;
  final String title;
  final int cost;
  final String summary;
  final double baseSuccessChance;
}

class VictoryStatus {
  const VictoryStatus({
    required this.achieved,
    required this.title,
    required this.summary,
  });
  final bool achieved;
  final String title;
  final String summary;
}

class V2Systems {
  const V2Systems._();

  static const List<RoyalLaw> laws = [
    RoyalLaw(
      id: 'chartered_guilds',
      branch: 'Civic',
      title: 'Chartered Merchant Guilds',
      effect: '+25% trade treaty gold bonus',
      prestigeCost: 60,
    ),
    RoyalLaw(
      id: 'granary_network',
      branch: 'Civic',
      title: 'Royal Granary Network',
      effect: 'Cuts famine unrest in half',
      prestigeCost: 90,
    ),
    RoyalLaw(
      id: 'royal_roads',
      branch: 'Civic',
      title: 'Paved Imperial Roads',
      effect: '+10% realm-wide caravan income',
      prestigeCost: 130,
    ),
    RoyalLaw(
      id: 'heavy_lancers',
      branch: 'Warfare',
      title: 'Heavy Lancers Order',
      effect: '+10% flank charge success',
      prestigeCost: 75,
    ),
    RoyalLaw(
      id: 'stone_bastions',
      branch: 'Warfare',
      title: 'Stone Bastion Mandate',
      effect: 'Forts reduce unrest further',
      prestigeCost: 110,
    ),
    RoyalLaw(
      id: 'siege_corps',
      branch: 'Warfare',
      title: 'Royal Siege Engineers',
      effect: 'Faster province conquest in wars',
      prestigeCost: 145,
    ),
    RoyalLaw(
      id: 'royal_envoys',
      branch: 'Statecraft',
      title: 'Sworn Royal Envoys',
      effect: '+8 treaty acceptance across realms',
      prestigeCost: 65,
    ),
    RoyalLaw(
      id: 'iron_edicts',
      branch: 'Statecraft',
      title: 'Sovereign Iron Edicts',
      effect: 'Doubles Dread deterrence vs rebels',
      prestigeCost: 100,
    ),
    RoyalLaw(
      id: 'imperial_chronicle',
      branch: 'Statecraft',
      title: 'Grand Imperial Archive',
      effect: '+15% dynasty legacy score at succession',
      prestigeCost: 140,
    ),
  ];

  static const List<EspionageOp> espionageOps = [
    EspionageOp(
      id: 'siphon_gold',
      title: 'Siphon Treasury',
      cost: 45,
      summary: 'Slip agents into rival vaults (+95 Gold on success).',
      baseSuccessChance: 0.62,
    ),
    EspionageOp(
      id: 'incite_unrest',
      title: 'Incite Border Unrest',
      cost: 40,
      summary: 'Spread pamphlets to weaken a rival border (+18 target unrest).',
      baseSuccessChance: 0.68,
    ),
    EspionageOp(
      id: 'fabricate_claim',
      title: 'Fabricate Dynasty Claim',
      cost: 55,
      summary: 'Forge ancient charters (+25 Prestige & war justification).',
      baseSuccessChance: 0.58,
    ),
    EspionageOp(
      id: 'sabotage_granaries',
      title: 'Sabotage Granaries',
      cost: 50,
      summary: 'Torch rival storehouses to destabilize their provinces (+18 unrest).',
      baseSuccessChance: 0.56,
    ),
    EspionageOp(
      id: 'bribe_guard',
      title: 'Bribe Captain of the Guard',
      cost: 65,
      summary: 'Extract tribute & court secrets (+95 Gold & +10 Prestige).',
      baseSuccessChance: 0.52,
    ),
  ];

  static const List<StorylineCard> storylines = [
    StorylineCard(
      id: 'heir_rivalry',
      title: 'Rivalry of the Bloodline',
      body:
          'Your heir publicly clashed with a powerful court duke during the winter feast. The nobles watch closely to see how the Crown responds.',
      choices: [
        StoryChoice(
          id: 'back_heir',
          label: 'Stand Behind Your Heir',
          hint: '+20 Prestige, +6 Unrest among old houses',
          goldDelta: 0,
          prestigeDelta: 20,
          unrestDelta: 6,
          dreadDelta: 4,
          statCheckLabel: 'DIPLOMACY',
        ),
        StoryChoice(
          id: 'bribe_duke',
          label: 'Quiet the Duke with Gold',
          hint: '-60 Gold, -8 Unrest across provinces',
          goldDelta: -60,
          prestigeDelta: 0,
          unrestDelta: -8,
          dreadDelta: -2,
          statCheckLabel: 'ECONOMY',
        ),
        StoryChoice(
          id: 'make_example',
          label: 'Make an Example',
          hint: '+15 Dread, +10 Prestige, +4 Unrest',
          goldDelta: 0,
          prestigeDelta: 10,
          unrestDelta: 4,
          dreadDelta: 15,
          statCheckLabel: 'WAR',
        ),
      ],
    ),
    StorylineCard(
      id: 'refugee_scholars',
      title: 'Caravan of Exiled Scholars',
      body:
          'Astronomers and cartographers fleeing a distant siege request sanctuary at your capital, offering star charts and trade ledgers.',
      choices: [
        StoryChoice(
          id: 'grant_shelter',
          label: 'Grant Royal Patronage',
          hint: '-45 Gold, +30 Prestige, -4 Unrest',
          goldDelta: -45,
          prestigeDelta: 30,
          unrestDelta: -4,
          dreadDelta: 0,
          statCheckLabel: 'LEARNING',
        ),
        StoryChoice(
          id: 'tax_entry',
          label: 'Sell Safe Passage',
          hint: '+70 Gold, +5 Unrest',
          goldDelta: 70,
          prestigeDelta: -5,
          unrestDelta: 5,
          dreadDelta: 2,
          statCheckLabel: 'ECONOMY',
        ),
      ],
    ),
    StorylineCard(
      id: 'smuggler_ring',
      title: 'Coastal Smuggler Syndicate',
      body:
          'Your Spymaster uncovered secret salt-and-steel barges operating along the outer cliffs. Seize their hoard or quietly recruit them?',
      choices: [
        StoryChoice(
          id: 'recruit_ring',
          label: 'Recruit into Shadow Network',
          hint: '+55 Gold, +10 Dread, +12 Prestige',
          goldDelta: 55,
          prestigeDelta: 12,
          unrestDelta: 0,
          dreadDelta: 10,
          statCheckLabel: 'INTRIGUE',
        ),
        StoryChoice(
          id: 'raid_cove',
          label: 'Burn the Smuggler Cove',
          hint: '-20 Gold, +22 Prestige, -10 Unrest',
          goldDelta: -20,
          prestigeDelta: 22,
          unrestDelta: -10,
          dreadDelta: 6,
          statCheckLabel: 'WAR',
        ),
      ],
    ),
    StorylineCard(
      id: 'harbor_plague',
      title: 'Fever at the Port Gates',
      body:
          'Merchant sailors arrive coughing black bile. Closing the harbor protects the people but strangles customs revenue.',
      choices: [
        StoryChoice(
          id: 'quarantine',
          label: 'Seal the Harbor',
          hint: '-50 Gold, +18 Prestige, -9 Unrest',
          goldDelta: -50,
          prestigeDelta: 18,
          unrestDelta: -9,
          dreadDelta: 0,
          statCheckLabel: 'LEARNING',
        ),
        StoryChoice(
          id: 'keep_open',
          label: 'Keep Trade Flowing',
          hint: '+65 Gold, +12 Unrest',
          goldDelta: 65,
          prestigeDelta: -8,
          unrestDelta: 12,
          dreadDelta: 6,
          statCheckLabel: 'ECONOMY',
        ),
      ],
    ),
    StorylineCard(
      id: 'tournament_ashes',
      title: 'Tournament of Ashes',
      body:
          'Knights from six realms gather beneath your banners to joust for honor. Sponsor the grand prize to rally loyalty and prestige.',
      choices: [
        StoryChoice(
          id: 'grand_tourney',
          label: 'Host the Grand Joust',
          hint: '-65 Gold, +40 Prestige, -10 Unrest',
          goldDelta: -65,
          prestigeDelta: 40,
          unrestDelta: -10,
          dreadDelta: 0,
          statCheckLabel: 'DIPLOMACY',
        ),
        StoryChoice(
          id: 'modest_melee',
          label: 'Collect Entry Fees Only',
          hint: '+45 Gold, +6 Prestige',
          goldDelta: 45,
          prestigeDelta: 6,
          unrestDelta: 2,
          dreadDelta: 0,
          statCheckLabel: 'ECONOMY',
        ),
      ],
    ),
    StorylineCard(
      id: 'black_market_relic',
      title: 'The Shattered Signet Relic',
      body:
          'A hooded peddler offers an obsidian signet ring allegedly forged for the First High King. Genuine relic or cunning trap?',
      choices: [
        StoryChoice(
          id: 'buy_relic',
          label: 'Purchase the Signet',
          hint: '-80 Gold, +48 Prestige, +8 Dread',
          goldDelta: -80,
          prestigeDelta: 48,
          unrestDelta: 0,
          dreadDelta: 8,
          statCheckLabel: 'LEARNING',
        ),
        StoryChoice(
          id: 'seize_relic',
          label: 'Arrest the Peddler & Seize It',
          hint: '+25 Prestige, +14 Dread, +5 Unrest',
          goldDelta: 0,
          prestigeDelta: 25,
          unrestDelta: 5,
          dreadDelta: 14,
          statCheckLabel: 'INTRIGUE',
        ),
      ],
    ),
    StorylineCard(
      id: 'mercenary_ultimatum',
      title: 'Free Company Ultimatum',
      body:
          'A veteran sellsword captain demands a retainer to guard the frontier — or threatens to sell his blades to your closest rival.',
      choices: [
        StoryChoice(
          id: 'hire_company',
          label: 'Hire the Free Company',
          hint: '-55 Gold, +18 Prestige, -6 Unrest',
          goldDelta: -55,
          prestigeDelta: 18,
          unrestDelta: -6,
          dreadDelta: 5,
          statCheckLabel: 'WAR',
        ),
        StoryChoice(
          id: 'call_bluff',
          label: 'Dismiss Him with Cold Steel',
          hint: '+12 Dread, +4 Unrest',
          goldDelta: 0,
          prestigeDelta: 8,
          unrestDelta: 4,
          dreadDelta: 12,
          statCheckLabel: 'INTRIGUE',
        ),
      ],
    ),
    StorylineCard(
      id: 'heretic_prophet',
      title: 'Prophet of the Embers',
      body:
          'A charismatic preacher warns the realm that the old crowns will burn unless the nobles share grain with the poor.',
      choices: [
        StoryChoice(
          id: 'debate_prophet',
          label: 'Debate Publicly & Donate Grain',
          hint: '-30 Gold, +26 Prestige, -10 Unrest',
          goldDelta: -30,
          prestigeDelta: 26,
          unrestDelta: -10,
          dreadDelta: -4,
          statCheckLabel: 'LEARNING',
        ),
        StoryChoice(
          id: 'silence_prophet',
          label: 'Silence the Preacher',
          hint: '+18 Dread, +8 Unrest',
          goldDelta: 0,
          prestigeDelta: 4,
          unrestDelta: 8,
          dreadDelta: 18,
          statCheckLabel: 'WAR',
        ),
      ],
    ),
  ];

  static String epithetForRuler(Ruler ruler) {
    final stats = [
      (label: 'the Golden', val: ruler.economy),
      (label: 'the Iron', val: ruler.war),
      (label: 'the Shadow', val: ruler.intrigue),
      (label: 'the Wise', val: ruler.learning),
      (label: 'the Silver-Tongued', val: ruler.diplomacy),
    ]..sort((a, b) => b.val.compareTo(a.val));
    return stats.first.label;
  }

  static StorylineCard pickStoryForTurn(int turn, Ruler ruler) {
    final idx = (turn + ruler.totalScore) % storylines.length;
    return storylines[idx];
  }

  /// Long-campaign epic victory thresholds so reigns span generations.
  static VictoryStatus evaluateVictory(GameState state) {
    final totalProvs = state.provinces.length;
    final owned = state.provincesOwnedBy(state.playerKingdomId).length;
    if (totalProvs > 0 && owned / totalProvs >= 0.80) {
      return const VictoryStatus(
        achieved: true,
        title: 'Imperial Conquest!',
        summary: 'You command over 80% of the Shattered Continent.',
      );
    }
    if (state.playerKingdom.treasury >= 8000) {
      return const VictoryStatus(
        achieved: true,
        title: 'Golden Hegemony!',
        summary: 'Your treasury surpasses 8,000 gold—kings bow to your coin.',
      );
    }
    final activeAllies =
        state.treaties.where((t) => t.involves(state.playerKingdomId)).length;
    if (activeAllies >= 5) {
      return const VictoryStatus(
        achieved: true,
        title: 'Diplomatic Sovereign!',
        summary: 'Five realms stand bound by your sworn treaties.',
      );
    }
    return const VictoryStatus(
      achieved: false,
      title: 'In Progress',
      summary: 'Hold 80% of provinces, 8,000 gold, or 5 active treaties to win.',
    );
  }
}
