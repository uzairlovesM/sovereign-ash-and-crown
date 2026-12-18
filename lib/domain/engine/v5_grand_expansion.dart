/// v5.0 Grand Expansion: CK3 Royal Court + EU4 inspired replayability systems.
/// Includes Great Monuments, Finite Mercenary Companies, Royal Artifacts,
/// Hold Court Petitions, Historical Ages, Trade Goods, and Virtue/Sin Traits.
class GreatMonument {
  const GreatMonument({
    required this.id,
    required this.name,
    required this.goldCost,
    required this.bonus,
    required this.tierLabel,
  });

  final String id;
  final String name;
  final int goldCost;
  final String bonus;
  final String tierLabel;
}

class MercenaryCompany {
  const MercenaryCompany({
    required this.id,
    required this.name,
    required this.origin,
    required this.cost,
    required this.manpowerBoost,
    required this.warNote,
  });

  final String id;
  final String name;
  final String origin;
  final int cost;
  final int manpowerBoost;
  final String warNote;
}

class RoyalArtifact {
  const RoyalArtifact({
    required this.id,
    required this.name,
    required this.slot,
    required this.rarity,
    required this.bonus,
  });

  final String id;
  final String name;
  final String slot;
  final String rarity;
  final String bonus;
}

class CourtPetition {
  const CourtPetition({
    required this.id,
    required this.petitioner,
    required this.issue,
    required this.approveLabel,
    required this.approveHint,
    required this.denyLabel,
    required this.denyHint,
  });

  final String id;
  final String petitioner;
  final String issue;
  final String approveLabel;
  final String approveHint;
  final String denyLabel;
  final String denyHint;
}

class HistoricalAge {
  const HistoricalAge({
    required this.name,
    required this.startYear,
    required this.bonus,
  });

  final String name;
  final int startYear;
  final String bonus;
}

class V5GrandExpansion {
  const V5GrandExpansion._();

  static const List<GreatMonument> monuments = [
    GreatMonument(
      id: 'iron_citadel',
      name: 'The Iron Citadel',
      goldCost: 220,
      bonus: '-10% revolt chance & +20 Prestige / age',
      tierLabel: 'Tier I',
    ),
    GreatMonument(
      id: 'grand_archive',
      name: 'Grand Imperial Archive',
      goldCost: 190,
      bonus: '+2 Learning & cheaper Royal Laws',
      tierLabel: 'Tier I',
    ),
    GreatMonument(
      id: 'guild_exchange',
      name: 'Gilded Guild Exchange',
      goldCost: 260,
      bonus: '+35 Gold trade income per season',
      tierLabel: 'Tier II',
    ),
    GreatMonument(
      id: 'sunspire_cathedral',
      name: 'Sunspire Cathedral',
      goldCost: 280,
      bonus: '-8 unrest across all provinces',
      tierLabel: 'Tier II',
    ),
    GreatMonument(
      id: 'sea_colossus',
      name: 'Colossus of Saltwind',
      goldCost: 340,
      bonus: '+25% coastal trade & +45 Prestige',
      tierLabel: 'Tier III',
    ),
    GreatMonument(
      id: 'obsidian_keep',
      name: 'Obsidian High Keep',
      goldCost: 400,
      bonus: '+30 Dread & max fortification aura',
      tierLabel: 'Tier III',
    ),
  ];

  static const List<MercenaryCompany> mercenaries = [
    MercenaryCompany(
      id: 'iron_wolves',
      name: 'The Iron Wolves',
      origin: 'Northern March',
      cost: 90,
      manpowerBoost: 450,
      warNote: 'Heavy shock infantry ideal for sieges.',
    ),
    MercenaryCompany(
      id: 'obsidian_guard',
      name: 'Obsidian Free Guard',
      origin: 'Ash Peaks',
      cost: 120,
      manpowerBoost: 620,
      warNote: 'Elite shield-wall veterans with high morale.',
    ),
    MercenaryCompany(
      id: 'amber_lancers',
      name: 'Amberfield Lancers',
      origin: 'Golden Plains',
      cost: 105,
      manpowerBoost: 510,
      warNote: 'Fast cavalry built for risky flank charges.',
    ),
    MercenaryCompany(
      id: 'saltwind_corsairs',
      name: 'Saltwind Corsairs',
      origin: 'Outer Isles',
      cost: 85,
      manpowerBoost: 380,
      warNote: 'Sea raiders who strike coastal supply lines.',
    ),
    MercenaryCompany(
      id: 'ashen_halberds',
      name: 'Ashen Halberds',
      origin: 'Oldcrown',
      cost: 140,
      manpowerBoost: 740,
      warNote: 'Renowned royal-guard regiment (limited contract).',
    ),
  ];

  static const List<RoyalArtifact> artifacts = [
    RoyalArtifact(
      id: 'crown_embers',
      name: 'Crown of Embers',
      slot: 'Regalia',
      rarity: 'Legendary',
      bonus: '+20 Prestige & +10 Dread',
    ),
    RoyalArtifact(
      id: 'blade_valen',
      name: 'Blade of Valen',
      slot: 'Weapon',
      rarity: 'Rare',
      bonus: '+2 War & +10% battle swing',
    ),
    RoyalArtifact(
      id: 'sovereign_signet',
      name: 'Sovereign Signet Ring',
      slot: 'Trinket',
      rarity: 'Epic',
      bonus: '+2 Diplomacy & +6 treaty score',
    ),
    RoyalArtifact(
      id: 'first_ledger',
      name: 'Ledger of the First Steward',
      slot: 'Book',
      rarity: 'Rare',
      bonus: '+2 Economy & +12g trade',
    ),
    RoyalArtifact(
      id: 'starlight_astrolabe',
      name: 'Starlight Astrolabe',
      slot: 'Court Display',
      rarity: 'Epic',
      bonus: '+2 Learning & sharper map vision',
    ),
    RoyalArtifact(
      id: 'iron_seal',
      name: 'Shadow Seal of the Keep',
      slot: 'Trinket',
      rarity: 'Rare',
      bonus: '+2 Intrigue & +8% espionage',
    ),
  ];

  static const List<CourtPetition> petitions = [
    CourtPetition(
      id: 'grain_tax_petition',
      petitioner: 'Guild of Bakers',
      issue: 'Requests lower grain levies during winter shortages.',
      approveLabel: 'Grant Tax Relief',
      approveHint: '-12 Unrest, +10 Prestige',
      denyLabel: 'Enforce Full Levy',
      denyHint: '+35 Gold, +8 Unrest',
    ),
    CourtPetition(
      id: 'bridge_toll_dispute',
      petitioner: 'Duke of Ironford',
      issue: 'Demands exclusive rights to collect river bridge tolls.',
      approveLabel: 'Award Toll Charter',
      approveHint: '+12 Relations, +15 Prestige',
      denyLabel: 'Keep Tolls Royal',
      denyHint: '+45 Gold, +6 Dread',
    ),
    CourtPetition(
      id: 'chronicler_grant',
      petitioner: 'Master Chronicler',
      issue: 'Seeks funds to record House history on gilded parchment.',
      approveLabel: 'Sponsor the Archive',
      approveHint: '+25 Prestige, -30 Gold',
      denyLabel: 'Decline Gracefully',
      denyHint: 'No cost, minor prestige loss',
    ),
    CourtPetition(
      id: 'frontier_wall',
      petitioner: 'Border Warden',
      issue: 'Warns of bandit raids and asks for timber to repair watchtowers.',
      approveLabel: 'Fortify Watchtowers',
      approveHint: '-40 Gold, -10 Unrest',
      denyLabel: 'Send Patrols Only',
      denyHint: '+8 Dread, +4 Unrest',
    ),
    CourtPetition(
      id: 'refugee_artisans',
      petitioner: 'Exiled Goldsmiths',
      issue: 'Offer masterwork craft in exchange for capital citizenship.',
      approveLabel: 'Welcome Artisans',
      approveHint: '+50 Gold trade value, +15 Prestige',
      denyLabel: 'Turn Them Away',
      denyHint: '+6 Unrest, +5 Dread',
    ),
  ];

  static const List<HistoricalAge> ages = [
    HistoricalAge(
      name: 'Age of Ash',
      startYear: 1142,
      bonus: 'Survive early borders & secure food.',
    ),
    HistoricalAge(
      name: 'Age of Guilds',
      startYear: 1148,
      bonus: '+10% trade caravan profits across realms.',
    ),
    HistoricalAge(
      name: 'Age of Crowns',
      startYear: 1156,
      bonus: 'Great Monuments grant double prestige.',
    ),
    HistoricalAge(
      name: 'Golden Sovereign Age',
      startYear: 1166,
      bonus: 'Peak glory — House legacy scores soar.',
    ),
  ];

  static const List<String> tradeGoods = [
    'Silk',
    'Iron Ore',
    'Amber Spice',
    'Ship Timber',
    'Gold Vein',
    'Sea Salt',
    'Warhorses',
    'Fine Grain',
  ];

  static String tradeGoodForProvince(int provinceId) =>
      tradeGoods[provinceId.abs() % tradeGoods.length];

  static HistoricalAge currentAge(int year) {
    var active = ages.first;
    for (final age in ages) {
      if (year >= age.startYear) {
        active = age;
      }
    }
    return active;
  }

  static String traitBonus(String trait) {
    return switch (trait) {
      'Ambitious' => '+12% expansion drive',
      'Shrewd' => '+10% trade yield',
      'Just' => '-6 province unrest',
      'Paranoid' => '+10% plot defense',
      'Chivalrous' => '+15% prestige gain',
      'Scholar' => '+12% law speed',
      _ => 'Distinct court modifier',
    };
  }
}
