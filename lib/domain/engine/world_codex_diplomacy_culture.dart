/// v13.0 Codex Part 2 — Exa-researched EU4 Diplomatic Actions,
/// CK3 Cultural Traditions, and Specialized Court Offices (44 entries total).
enum DipCategory { alliance, influence, relations, dynastic, covert }

class DiplomaticActionSpec {
  const DiplomaticActionSpec({
    required this.id,
    required this.category,
    required this.name,
    required this.summary,
    this.goldCost = 0,
    this.requiresTechId,
  });

  final String id;
  final DipCategory category;
  final String name;
  final String summary;
  final int goldCost;
  final String? requiresTechId;
}

class CulturalTraditionSpec {
  const CulturalTraditionSpec({
    required this.id,
    required this.name,
    required this.bonus,
  });

  final String id;
  final String name;
  final String bonus;
}

class CourtOfficeSpec {
  const CourtOfficeSpec({
    required this.id,
    required this.title,
    required this.monthlySalary,
    required this.effect,
  });

  final String id;
  final String title;
  final double monthlySalary;
  final String effect;
}

class WorldCodexDiplomacyCulture {
  const WorldCodexDiplomacyCulture._();

  // 20 EU4-inspired Diplomatic Actions (5 categories x 4)
  static const List<DiplomaticActionSpec> diplomaticActions = [
    DiplomaticActionSpec(id: 'form_alliance', category: DipCategory.alliance, name: 'Form Alliance', summary: 'Mutual offensive & defensive war pact.'),
    DiplomaticActionSpec(id: 'join_coalition', category: DipCategory.alliance, name: 'Join Coalition', summary: 'Band together against an aggressive conqueror.'),
    DiplomaticActionSpec(id: 'call_to_arms', category: DipCategory.alliance, name: 'Call to Arms', summary: 'Summon sworn allies into an active war.'),
    DiplomaticActionSpec(id: 'break_alliance', category: DipCategory.alliance, name: 'Break Alliance', summary: 'Dissolve alliance (triggers 5-year truce penalty).'),

    DiplomaticActionSpec(id: 'enforce_peace', category: DipCategory.influence, name: 'Enforce Peace', summary: 'Demand an aggressor halt their war or face yours.', requiresTechId: 'diplomatic_corps'),
    DiplomaticActionSpec(id: 'proclaim_guarantee', category: DipCategory.influence, name: 'Proclaim Guarantee', summary: 'Pledge to defend a smaller realm from invasion.'),
    DiplomaticActionSpec(id: 'send_warning', category: DipCategory.influence, name: 'Send Warning', summary: 'Threaten intervention if a neighbor attacks anyone.'),
    DiplomaticActionSpec(id: 'demand_tribute', category: DipCategory.influence, name: 'Demand Tribute', summary: 'Extract yearly gold from weaker neighbors.'),

    DiplomaticActionSpec(id: 'send_gift', category: DipCategory.relations, name: 'Send Royal Gift', summary: 'Boost target opinion by +20 immediately.', goldCost: 65),
    DiplomaticActionSpec(id: 'issue_insult', category: DipCategory.relations, name: 'Issue Diplomatic Insult', summary: 'Humiliate a rival court (+10 Prestige, -30 Relations).'),
    DiplomaticActionSpec(id: 'improve_relations', category: DipCategory.relations, name: 'Dispatch Envoy', summary: 'Slowly raise relations every month over 1 year.'),
    DiplomaticActionSpec(id: 'offer_loan', category: DipCategory.relations, name: 'Offer State Loan', summary: 'Lend gold at interest to gain leverage.', goldCost: 120),

    DiplomaticActionSpec(id: 'royal_marriage', category: DipCategory.dynastic, name: 'Royal Marriage', summary: 'Bind dynasties, boost treaty score & heir traits.'),
    DiplomaticActionSpec(id: 'offer_vassal', category: DipCategory.dynastic, name: 'Offer Vassalization', summary: 'Bring a smaller friendly realm under your banner.', requiresTechId: 'diplomatic_corps'),
    DiplomaticActionSpec(id: 'claim_throne', category: DipCategory.dynastic, name: 'Claim Throne', summary: 'Gain casus belli through dynastic ties.', requiresTechId: 'imperial_law'),
    DiplomaticActionSpec(id: 'designate_heir', category: DipCategory.dynastic, name: 'Designate Heir', summary: 'Confirm succession order before noble factions form.'),

    DiplomaticActionSpec(id: 'fabricate_claim', category: DipCategory.covert, name: 'Fabricate Claim', summary: 'Forge legal claim on a border province.', goldCost: 50, requiresTechId: 'spy_network'),
    DiplomaticActionSpec(id: 'sow_discontent', category: DipCategory.covert, name: 'Sow Discontent', summary: 'Raise unrest across target realm provinces.', goldCost: 45, requiresTechId: 'spy_network'),
    DiplomaticActionSpec(id: 'support_rebels', category: DipCategory.covert, name: 'Fund Rebels', summary: 'Arm dissidents to trigger a rival uprising.', goldCost: 90, requiresTechId: 'spy_network'),
    DiplomaticActionSpec(id: 'infiltrate_admin', category: DipCategory.covert, name: 'Infiltrate Court', summary: 'Reveal enemy troop counts & treasury fog-of-war.', goldCost: 60, requiresTechId: 'spy_network'),
  ];

  // 12 CK3-inspired Cultural Traditions
  static const List<CulturalTraditionSpec> traditions = [
    CulturalTraditionSpec(id: 'chivalric_code', name: 'Chivalric Code', bonus: '+15% cavalry shock & prestige from victories'),
    CulturalTraditionSpec(id: 'merchant_guilds', name: 'Merchant Guilds', bonus: '+18% trade node power & caravan gold'),
    CulturalTraditionSpec(id: 'hilltop_forts', name: 'Hilltop Fortresses', bonus: '+20% highland fort defense & garrison'),
    CulturalTraditionSpec(id: 'seafaring_lore', name: 'Seafaring Lore', bonus: '+25% coastal trade range & port income'),
    CulturalTraditionSpec(id: 'ironworking', name: 'Master Ironworking', bonus: '-10% military unit recruitment cost'),
    CulturalTraditionSpec(id: 'agrarian_surplus', name: 'Agrarian Surplus', bonus: '+15% grain yield in plains & coast'),
    CulturalTraditionSpec(id: 'court_intrigue', name: 'Courtly Intrigue', bonus: '+15% hostile scheme discovery & speed'),
    CulturalTraditionSpec(id: 'stoic_discipline', name: 'Stoic Discipline', bonus: '+15% army morale recovery rate'),
    CulturalTraditionSpec(id: 'legal_scholars', name: 'Legal Scholars', bonus: '-15% realm unrest & faster law adoption'),
    CulturalTraditionSpec(id: 'forest_ambush', name: 'Forest Ambushers', bonus: '+22% ambush effectiveness in woodland'),
    CulturalTraditionSpec(id: 'nomadic_riders', name: 'Steppe Riders', bonus: '+18% march speed across open plains'),
    CulturalTraditionSpec(id: 'arch_mastery', name: 'Stonecraft Mastery', bonus: '-15% monument & building build time'),
  ];

  // 12 Specialized Court Offices with monthly salaries
  static const List<CourtOfficeSpec> courtOffices = [
    CourtOfficeSpec(id: 'master_coin', title: 'Master of Coin', monthlySalary: 6.0, effect: '+10% monthly tax income'),
    CourtOfficeSpec(id: 'high_marshal', title: 'High Marshal', monthlySalary: 7.0, effect: '+10% army combat strength'),
    CourtOfficeSpec(id: 'spymaster_gen', title: 'Spymaster General', monthlySalary: 6.5, effect: '+12% plot discovery & defense'),
    CourtOfficeSpec(id: 'lord_chancellor', title: 'Lord Chancellor', monthlySalary: 5.5, effect: '+6 treaty acceptance score'),
    CourtOfficeSpec(id: 'royal_physician', title: 'Royal Physician', monthlySalary: 5.0, effect: '-40% plague severity & +longevity'),
    CourtOfficeSpec(id: 'court_architect', title: 'Court Architect', monthlySalary: 5.5, effect: '-12% building & fort gold cost'),
    CourtOfficeSpec(id: 'master_horse', title: 'Master of Horse', monthlySalary: 4.5, effect: '+12% cavalry shock & speed'),
    CourtOfficeSpec(id: 'chief_inquisitor', title: 'Chief Inquisitor', monthlySalary: 5.0, effect: '-6 unrest in newly conquered lands'),
    CourtOfficeSpec(id: 'royal_tutor', title: 'Royal Tutor', monthlySalary: 4.0, effect: '+1 random attribute boost for heir'),
    CourtOfficeSpec(id: 'keeper_seals', title: 'Keeper of the Seals', monthlySalary: 4.5, effect: '+10% daily research speed'),
    CourtOfficeSpec(id: 'fleet_admiral', title: 'Admiral of the Fleet', monthlySalary: 6.0, effect: '+20% coastal trade node power'),
    CourtOfficeSpec(id: 'poet_laureate', title: 'Poet Laureate', monthlySalary: 3.0, effect: '+4 Prestige every season'),
  ];
}
