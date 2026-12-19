/// v13.0 Codex Part 1 — Exa-researched EU4/CK3 Province Buildings,
/// Military Unit Roster, and Trade Node Network (42 entries total).
enum BuildingCategory { government, military, economy, infrastructure }

class ProvinceBuilding {
  const ProvinceBuilding({
    required this.id,
    required this.category,
    required this.name,
    required this.goldCost,
    required this.buildDays,
    required this.effect,
    this.requiresBuildingId,
    this.requiresTechId,
  });

  final String id;
  final BuildingCategory category;
  final String name;
  final int goldCost;
  final int buildDays;
  final String effect;
  final String? requiresBuildingId;
  final String? requiresTechId;
}

enum UnitArm { infantry, cavalry, siege }

class UnitTypeSpec {
  const UnitTypeSpec({
    required this.id,
    required this.arm,
    required this.name,
    required this.recruitCost,
    required this.monthlyUpkeep,
    required this.firePower,
    required this.shockPower,
    required this.morale,
    this.requiresTechId,
  });

  final String id;
  final UnitArm arm;
  final String name;
  final int recruitCost;
  final double monthlyUpkeep;
  final int firePower;
  final int shockPower;
  final int morale;
  final String? requiresTechId;
}

class TradeNodeSpec {
  const TradeNodeSpec({
    required this.id,
    required this.name,
    required this.baseValue,
    required this.downstreamNodeId,
    required this.specialtyGood,
  });

  final String id;
  final String name;
  final double baseValue;
  final String? downstreamNodeId;
  final String specialtyGood;
}

class WorldCodexBuildingsUnits {
  const WorldCodexBuildingsUnits._();

  // 24 Prerequisite-Gated Province Buildings (4 categories x 6 tiers)
  static const List<ProvinceBuilding> buildings = [
    // Government (6)
    ProvinceBuilding(id: 'shrine', category: BuildingCategory.government, name: 'Local Shrine', goldCost: 50, buildDays: 90, effect: '+1.0 Tax & -2 unrest'),
    ProvinceBuilding(id: 'courthouse', category: BuildingCategory.government, name: 'Courthouse', goldCost: 75, buildDays: 120, effect: '-4 unrest & faster law enforcement', requiresBuildingId: 'shrine'),
    ProvinceBuilding(id: 'spy_agency', category: BuildingCategory.government, name: 'Spy Agency', goldCost: 100, buildDays: 150, effect: '+50% local spy defense', requiresBuildingId: 'courthouse', requiresTechId: 'royal_scribes'),
    ProvinceBuilding(id: 'town_hall', category: BuildingCategory.government, name: 'Town Hall', goldCost: 150, buildDays: 180, effect: '+20% tax & +10% fort defense', requiresBuildingId: 'spy_agency', requiresTechId: 'coinage'),
    ProvinceBuilding(id: 'royal_college', category: BuildingCategory.government, name: 'Royal College', goldCost: 240, buildDays: 240, effect: '+1.5 daily research & -3 unrest', requiresBuildingId: 'town_hall', requiresTechId: 'diplomatic_corps'),
    ProvinceBuilding(id: 'grand_cathedral', category: BuildingCategory.government, name: 'Grand Cathedral', goldCost: 420, buildDays: 360, effect: '-8 unrest & +30 Prestige/year', requiresBuildingId: 'royal_college', requiresTechId: 'imperial_law'),

    // Military (6)
    ProvinceBuilding(id: 'armory', category: BuildingCategory.military, name: 'Armory', goldCost: 55, buildDays: 90, effect: '+10% levy speed & -5% recruit cost'),
    ProvinceBuilding(id: 'training_fields', category: BuildingCategory.military, name: 'Training Fields', goldCost: 85, buildDays: 120, effect: '+12% morale recovery & +10% manpower', requiresBuildingId: 'armory', requiresTechId: 'militia_drill'),
    ProvinceBuilding(id: 'barracks', category: BuildingCategory.military, name: 'Stone Barracks', goldCost: 125, buildDays: 160, effect: '+350 max local garrison', requiresBuildingId: 'training_fields', requiresTechId: 'masonry_forts'),
    ProvinceBuilding(id: 'star_bastion', category: BuildingCategory.military, name: 'Star Bastion', goldCost: 190, buildDays: 220, effect: '+25% siege defense duration', requiresBuildingId: 'barracks', requiresTechId: 'masonry_forts'),
    ProvinceBuilding(id: 'war_foundry', category: BuildingCategory.military, name: 'War Foundry', goldCost: 260, buildDays: 280, effect: '+15% shock & siege power', requiresBuildingId: 'star_bastion', requiresTechId: 'heavy_cavalry'),
    ProvinceBuilding(id: 'imperial_citadel', category: BuildingCategory.military, name: 'Imperial Citadel', goldCost: 460, buildDays: 360, effect: 'Max Fort aura & +25% local defense', requiresBuildingId: 'war_foundry', requiresTechId: 'standing_army'),

    // Economy (6)
    ProvinceBuilding(id: 'market_square', category: BuildingCategory.economy, name: 'Market Square', goldCost: 50, buildDays: 90, effect: '+15% local trade power'),
    ProvinceBuilding(id: 'trade_depot', category: BuildingCategory.economy, name: 'Trade Depot', goldCost: 90, buildDays: 140, effect: '+20% caravan gold flow', requiresBuildingId: 'market_square', requiresTechId: 'coinage'),
    ProvinceBuilding(id: 'guild_hall', category: BuildingCategory.economy, name: 'Merchant Guild Hall', goldCost: 140, buildDays: 180, effect: '+25% production yield', requiresBuildingId: 'trade_depot', requiresTechId: 'guild_charters'),
    ProvinceBuilding(id: 'silk_exchange', category: BuildingCategory.economy, name: 'Silk Exchange', goldCost: 210, buildDays: 220, effect: '+35% trade efficiency in node', requiresBuildingId: 'guild_hall', requiresTechId: 'guild_charters'),
    ProvinceBuilding(id: 'royal_mint', category: BuildingCategory.economy, name: 'Royal Mint', goldCost: 290, buildDays: 280, effect: '+20% tax & -8% upkeep', requiresBuildingId: 'silk_exchange', requiresTechId: 'central_bank'),
    ProvinceBuilding(id: 'imperial_bank', category: BuildingCategory.economy, name: 'Imperial Reserve', goldCost: 450, buildDays: 360, effect: '+40g monthly interest reserve', requiresBuildingId: 'royal_mint', requiresTechId: 'central_bank'),

    // Infrastructure (6)
    ProvinceBuilding(id: 'dirt_road', category: BuildingCategory.infrastructure, name: 'Patrol Roads', goldCost: 40, buildDays: 60, effect: '+10% army march speed'),
    ProvinceBuilding(id: 'cobble_highway', category: BuildingCategory.infrastructure, name: 'Cobble Highway', goldCost: 80, buildDays: 120, effect: '+20% march & caravan speed', requiresBuildingId: 'dirt_road'),
    ProvinceBuilding(id: 'stone_bridge', category: BuildingCategory.infrastructure, name: 'Stone River Bridge', goldCost: 115, buildDays: 150, effect: 'Eliminates river crossing penalty', requiresBuildingId: 'cobble_highway', requiresTechId: 'masonry_forts'),
    ProvinceBuilding(id: 'aqueduct', category: BuildingCategory.infrastructure, name: 'Grand Aqueduct', goldCost: 170, buildDays: 200, effect: '+18% population growth & -4 disease', requiresBuildingId: 'stone_bridge', requiresTechId: 'crop_rotation'),
    ProvinceBuilding(id: 'canal_lock', category: BuildingCategory.infrastructure, name: 'Trade Canal', goldCost: 250, buildDays: 260, effect: '+22% inland grain & gold transport', requiresBuildingId: 'aqueduct', requiresTechId: 'guild_charters'),
    ProvinceBuilding(id: 'grand_port', category: BuildingCategory.infrastructure, name: 'Grand Maritime Port', goldCost: 390, buildDays: 330, effect: '+40% coastal trade range', requiresBuildingId: 'canal_lock', requiresTechId: 'central_bank'),
  ];

  // 12 Distinct Military Unit Types (Infantry / Cavalry / Siege)
  static const List<UnitTypeSpec> units = [
    UnitTypeSpec(id: 'peasant_levy', arm: UnitArm.infantry, name: 'Peasant Levy', recruitCost: 20, monthlyUpkeep: 0.9, firePower: 1, shockPower: 2, morale: 2),
    UnitTypeSpec(id: 'halberdiers', arm: UnitArm.infantry, name: 'Halberdiers', recruitCost: 35, monthlyUpkeep: 1.5, firePower: 1, shockPower: 4, morale: 3, requiresTechId: 'militia_drill'),
    UnitTypeSpec(id: 'men_at_arms', arm: UnitArm.infantry, name: 'Men-at-Arms', recruitCost: 50, monthlyUpkeep: 2.2, firePower: 2, shockPower: 5, morale: 4, requiresTechId: 'masonry_forts'),
    UnitTypeSpec(id: 'royal_guard', arm: UnitArm.infantry, name: 'Royal Guard', recruitCost: 80, monthlyUpkeep: 3.4, firePower: 3, shockPower: 7, morale: 6, requiresTechId: 'standing_army'),

    UnitTypeSpec(id: 'light_scouts', arm: UnitArm.cavalry, name: 'Light Scouts', recruitCost: 38, monthlyUpkeep: 1.8, firePower: 1, shockPower: 3, morale: 3),
    UnitTypeSpec(id: 'lancers', arm: UnitArm.cavalry, name: 'Border Lancers', recruitCost: 60, monthlyUpkeep: 2.8, firePower: 1, shockPower: 6, morale: 4, requiresTechId: 'militia_drill'),
    UnitTypeSpec(id: 'heavy_knights', arm: UnitArm.cavalry, name: 'Heavy Shock Knights', recruitCost: 95, monthlyUpkeep: 4.1, firePower: 1, shockPower: 9, morale: 6, requiresTechId: 'heavy_cavalry'),
    UnitTypeSpec(id: 'horse_archers', arm: UnitArm.cavalry, name: 'Steppe Horse Archers', recruitCost: 75, monthlyUpkeep: 3.2, firePower: 5, shockPower: 4, morale: 4, requiresTechId: 'heavy_cavalry'),

    UnitTypeSpec(id: 'battering_ram', arm: UnitArm.siege, name: 'Battering Ram', recruitCost: 45, monthlyUpkeep: 1.6, firePower: 2, shockPower: 2, morale: 2),
    UnitTypeSpec(id: 'mangonel', arm: UnitArm.siege, name: 'Mangonel Catapult', recruitCost: 70, monthlyUpkeep: 2.9, firePower: 5, shockPower: 1, morale: 2, requiresTechId: 'masonry_forts'),
    UnitTypeSpec(id: 'trebuchet', arm: UnitArm.siege, name: 'Counterweight Trebuchet', recruitCost: 110, monthlyUpkeep: 4.3, firePower: 8, shockPower: 1, morale: 3, requiresTechId: 'heavy_cavalry'),
    UnitTypeSpec(id: 'bombard', arm: UnitArm.siege, name: 'Royal Bombard Cannon', recruitCost: 160, monthlyUpkeep: 6.0, firePower: 12, shockPower: 2, morale: 4, requiresTechId: 'standing_army'),
  ];

  // 6 Connected Trade Nodes with downstream steering
  static const List<TradeNodeSpec> tradeNodes = [
    TradeNodeSpec(id: 'amber_valley', name: 'Amber Valley', baseValue: 24.0, downstreamNodeId: 'ironford_crossing', specialtyGood: 'Amber Spice'),
    TradeNodeSpec(id: 'highspire_pass', name: 'Highspire Pass', baseValue: 20.0, downstreamNodeId: 'ironford_crossing', specialtyGood: 'Iron Ore'),
    TradeNodeSpec(id: 'ironford_crossing', name: 'Ironford Crossing', baseValue: 34.0, downstreamNodeId: 'gilded_delta', specialtyGood: 'Silk'),
    TradeNodeSpec(id: 'duskwatch_bay', name: 'Duskwatch Bay', baseValue: 28.0, downstreamNodeId: 'saltwind_strait', specialtyGood: 'Sea Salt'),
    TradeNodeSpec(id: 'saltwind_strait', name: 'Saltwind Strait', baseValue: 38.0, downstreamNodeId: 'gilded_delta', specialtyGood: 'Ship Timber'),
    TradeNodeSpec(id: 'gilded_delta', name: 'Gilded Delta', baseValue: 52.0, downstreamNodeId: null, specialtyGood: 'Gold Vein'),
  ];
}
