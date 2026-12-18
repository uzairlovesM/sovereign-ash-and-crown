import '../models/game_state.dart';
import '../models/kingdom.dart';
import '../models/province.dart';

enum AdviceSeverity { critical, opportunity, strategy }

class AdviceItem {
  const AdviceItem({
    required this.title,
    required this.reason,
    required this.actionHint,
    required this.severity,
  });

  final String title;
  final String reason;
  final String actionHint;
  final AdviceSeverity severity;
}

enum GameLengthMode {
  skirmish('Skirmish', '20 Seasons (~5 yrs) • Fast decisive reign'),
  classic('Classic', '60 Seasons (~15 yrs) • Balanced empire arc'),
  grand('Grand Chronicle', '120 Seasons (~30 yrs) • Multi-age epic'),
  immortal('Immortal Dynasty', 'Endless • Rule through generations');

  const GameLengthMode(this.label, this.summary);
  final String label;
  final String summary;
}

class TutorialStep {
  const TutorialStep({
    required this.title,
    required this.body,
    required this.tip,
  });

  final String title;
  final String body;
  final String tip;
}

/// Real heuristic strategic intelligence engine that inspects the player's
/// live GameState and produces concrete, prioritized advice.
class RoyalAdvisorEngine {
  const RoyalAdvisorEngine._();

  static const List<TutorialStep> tutorialSteps = [
    TutorialStep(
      title: 'I. Command the Living Atlas',
      body:
          'Tap any province to inspect gold, grain, fort level, and exact unrest factors. Use the mode chips (Political, Unrest, Wealth, Biomes) to read the continent at a glance.',
      tip: 'Pinch to zoom • Tap Play (▶) for auto-advance with crisis auto-pause.',
    ),
    TutorialStep(
      title: 'II. Balance Coin, Grain & Order',
      body:
          'Seasons shift your harvests: Summer boosts gold, Autumn overflows granaries, and Winter cuts grain. Keep unrest low with Balanced taxes, Forts, Feasts, or Pardon/Execute decrees.',
      tip: 'Watch Avg Unrest in Realm — above 78% sparks rebellion.',
    ),
    TutorialStep(
      title: 'III. Transparent Diplomacy',
      body:
          'In Diplomacy, every Treaty displays a live Acceptance Score and exact breakdown before you sign. Trade Agreements send animated golden caravans across the map.',
      tip: 'Ruler personalities matter: Greedy loves Tribute, Paranoid resists pacts.',
    ),
    TutorialStep(
      title: 'IV. Tactical Wars & Espionage',
      body:
          'Wars use interactive Battle Decision Cards (Flank Charge, Hold Bridge, Night Raid) scaled by your ruler attributes. Use Spymaster ops to siphon gold or weaken borders first.',
      tip: 'Check the Live Power Rankings leaderboard to pick vulnerable targets.',
    ),
    TutorialStep(
      title: 'V. Your Unique Destiny',
      body:
          'Every world seed generates a fresh scenario, 2 World Mutators, a Kingdom Doctrine, and 3 Dynamic Ambitions. Tap the AI Advisor icon on the Map anytime for live tactical counsel.',
      tip: 'Save up to 3 campaigns in Chronicle & chase Victory or the Hall of Sovereigns.',
    ),
  ];

  static List<AdviceItem> analyze(GameState state) {
    final advice = <AdviceItem>[];
    final player = state.playerKingdom;
    final owned = state.provincesOwnedBy(player.id);
    final grainNet = state.grainIncomeFor(player.id) - owned.length * 8;
    final goldNet = state.goldIncomeFor(player.id);

    // 1. Critical Famine Warning
    if (player.grain <= 60 || grainNet < 0) {
      final turnsLeft = grainNet < 0 ? (player.grain / (-grainNet)).ceil() : 99;
      advice.add(
        AdviceItem(
          title: 'Granary Shortage Detected',
          reason:
              'Current grain is ${player.grain} (${grainNet >= 0 ? '+' : ''}$grainNet/season). Famine sparks +10 unrest across every province.',
          actionHint: turnsLeft <= 4
              ? 'CRITICAL: Only ~$turnsLeft seasons left! Annex a Plains province or cut expansion.'
              : 'Prepare reserves before Winter (-12% grain harvest).',
          severity: AdviceSeverity.critical,
        ),
      );
    }

    // 2. Rebellion Hotspot Detection
    final hotspots = List<Province>.from(owned.where((p) => p.unrest >= 52))
      ..sort((a, b) => b.unrest.compareTo(a.unrest));
    if (hotspots.isNotEmpty) {
      final top = hotspots.first;
      advice.add(
        AdviceItem(
          title: 'Rebellion Risk in ${top.name} (${top.unrest}%)',
          reason:
              '${hotspots.length} province(s) show elevated unrest under ${player.taxLevel.name} taxes.',
          actionHint: player.treasury >= 70
              ? 'Host a Royal Banquet (70g), upgrade ${top.name} fort, or grant Amnesty.'
              : 'Lower tax policy to Low (-4 unrest/season) immediately.',
          severity: top.unrest >= 70
              ? AdviceSeverity.critical
              : AdviceSeverity.strategy,
        ),
      );
    }

    // 3. Active War Decision Alert
    for (final w in state.wars) {
      if (w.pendingBattleTitle != null) {
        final enemyId =
            w.attackerId == player.id ? w.defenderId : w.attackerId;
        final enemy = state.kingdoms.firstWhere((k) => k.id == enemyId);
        advice.add(
          AdviceItem(
            title: 'Battle Awaits vs ${enemy.name}',
            reason: 'Decision pending: ${w.pendingBattleTitle}.',
            actionHint:
                'Open Diplomacy now to pick your best tactical card based on War (${state.playerRuler.war}) or Intrigue (${state.playerRuler.intrigue}).',
            severity: AdviceSeverity.critical,
          ),
        );
      }
    }

    // 4. Weakest Rival Opportunity Scan
    final rivals = state.kingdoms.where((k) => !k.isPlayer).toList();
    if (rivals.isNotEmpty && state.wars.isEmpty) {
      rivals.sort(
        (a, b) => state
            .provincesOwnedBy(a.id)
            .length
            .compareTo(state.provincesOwnedBy(b.id).length),
      );
      final weakest = rivals.first;
      final weakCount = state.provincesOwnedBy(weakest.id).length;
      if (weakCount > 0 && player.manpower >= 900) {
        advice.add(
          AdviceItem(
            title: 'Expansion Target: ${weakest.name}',
            reason:
                'They hold only $weakCount province(s) while your manpower stands at ${player.manpower}.',
            actionHint:
                'Incite border unrest via Espionage first, then declare war to annex quickly.',
            severity: AdviceSeverity.opportunity,
          ),
        );
      }
    }

    // 5. High Treasury Investment Opportunity
    if (player.treasury >= 240 && goldNet > 0) {
      advice.add(
        AdviceItem(
          title: 'Treasury Surplus (${player.treasury}g)',
          reason: 'Income is +$goldNet/season. Idle gold does not defend borders.',
          actionHint:
              'Raise a Great Monument, hire a Mercenary Company, or upgrade frontier forts.',
          severity: AdviceSeverity.opportunity,
        ),
      );
    }

    // 6. Diplomatic Trade Opportunity
    final treatyCount =
        state.treaties.where((t) => t.involves(player.id)).length;
    if (treatyCount < 2) {
      final friendliest = List<Kingdom>.from(rivals)
        ..sort((a, b) => b.relationToPlayer.compareTo(a.relationToPlayer));
      if (friendliest.isNotEmpty) {
        advice.add(
          AdviceItem(
            title: 'Trade Pact with ${friendliest.first.name}',
            reason:
                'You only have $treatyCount active treaty(ies). Trade agreements add +18 gold/season.',
            actionHint:
                'Their relation is ${friendliest.first.relationToPlayer}—best candidate for a profitable pact.',
            severity: AdviceSeverity.strategy,
          ),
        );
      }
    }

    if (advice.isEmpty) {
      advice.add(
        const AdviceItem(
          title: 'Realm Stands Steady',
          reason: 'No urgent crises detected across your provinces or borders.',
          actionHint:
              'Advance seasons to collect tribute, build Wonders, and pursue Dynamic Ambitions.',
          severity: AdviceSeverity.strategy,
        ),
      );
    }
    return advice;
  }
}
