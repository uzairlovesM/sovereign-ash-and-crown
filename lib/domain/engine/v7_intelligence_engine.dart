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
  skirmish('Skirmish', '40 Seasons (~10 yrs) • Swift campaign'),
  classic('Classic', '100 Seasons (~25 yrs) • Full rise of a crown'),
  grand('Grand Chronicle', '200 Seasons (~50 yrs) • Multi-generation epic'),
  immortal('Immortal Dynasty', 'Endless • Rule through centuries');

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

/// Immersive Court Whispers & Spy Dispatches (NO cheat-sheet hand-holding).
/// Surfaces fog-of-war rumors from across the continent so the player reads
/// the signs and makes their own master-strategist decisions.
class RoyalAdvisorEngine {
  const RoyalAdvisorEngine._();

  static const List<TutorialStep> tutorialSteps = [
    TutorialStep(
      title: 'I. Command the Living Atlas',
      body:
          'Tap any province to inspect gold, grain, fort level, and exact unrest factors. Switch overlays (Political, Unrest, Wealth, Biomes) to read the continent like a true cartographer.',
      tip: 'Pinch to zoom • Tap Play (▶) for auto-advance with crisis auto-pause.',
    ),
    TutorialStep(
      title: 'II. Balance Coin, Grain & Order',
      body:
          'Seasons shift your harvests: Summer boosts gold, Autumn fills granaries, and Winter bites hard. Keep unrest in check through taxation, forts, royal banquets, or decrees.',
      tip: 'Above 78% unrest can ignite rebellion across a province.',
    ),
    TutorialStep(
      title: 'III. Living AI Realms',
      body:
          'Rival kingdoms think and act for themselves — adjusting taxes, fortifying borders, fighting AI vs AI wars, and launching counter-offensives during sieges.',
      tip: 'Watch the Chronicle & Power Rankings as empires rise and fall.',
    ),
    TutorialStep(
      title: 'IV. Transparent Diplomacy & War',
      body:
          'Every treaty previews its exact Acceptance Score before signing. Wars unfold through multi-season Battle Decision Cards scaled by your ruler attributes.',
      tip: 'Use Spy Dispatches for rumors, then choose your own bold strategy.',
    ),
    TutorialStep(
      title: 'V. Your Unique Long Chronicle',
      body:
          'Every seed rolls a new scenario, 2 World Mutators, a Kingdom Doctrine, and 3 Dynamic Ambitions. Rule across generations until your dynasty claims Victory or the Hall of Sovereigns.',
      tip: 'Save up to 3 campaigns in Chronicle at any time.',
    ),
  ];

  static List<AdviceItem> analyze(GameState state) {
    final dispatches = <AdviceItem>[];
    final player = state.playerKingdom;
    final owned = state.provincesOwnedBy(player.id);
    final grainNet = state.grainIncomeFor(player.id) - owned.length * 8;

    // Rumor 1: Internal grain whispers
    if (player.grain <= 90 || grainNet < 0) {
      dispatches.add(
        AdviceItem(
          title: 'Granary Rumor',
          reason:
              'Bakers murmur that the capital cellars may not outlast a bitter frost.',
          actionHint: 'Source: Steward Ledger (${player.grain} grain remaining)',
          severity: AdviceSeverity.critical,
        ),
      );
    }

    // Rumor 2: Local discontent whisper (no spoon-feeding instructions)
    final hotspots = List<Province>.from(owned.where((p) => p.unrest >= 55))
      ..sort((a, b) => b.unrest.compareTo(a.unrest));
    if (hotspots.isNotEmpty) {
      final top = hotspots.first;
      dispatches.add(
        AdviceItem(
          title: 'Whispers from ${top.name}',
          reason:
              'Tavern-keepers report hushed gatherings beneath the walls after dusk.',
          actionHint: 'Source: Local Watch (Unrest ${top.unrest}%)',
          severity: top.unrest >= 72
              ? AdviceSeverity.critical
              : AdviceSeverity.strategy,
        ),
      );
    }

    // Rumor 3: Active war front dispatch
    for (final w in state.wars) {
      if (w.pendingBattleTitle != null) {
        final enemyId =
            w.attackerId == player.id ? w.defenderId : w.attackerId;
        final enemy = state.kingdoms.firstWhere((k) => k.id == enemyId);
        dispatches.add(
          AdviceItem(
            title: 'Courier from the Front',
            reason:
                '${enemy.name} scouts were spotted advancing at dusk near the contested ridge.',
            actionHint: 'Source: Field Marshal (${w.pendingBattleTitle})',
            severity: AdviceSeverity.critical,
          ),
        );
      }
    }

    // Rumor 4: Distant rival movement (fog-of-war style)
    final rivals = state.kingdoms.where((k) => !k.isPlayer).toList();
    if (rivals.isNotEmpty) {
      final idx = (state.turn + state.seed) % rivals.length;
      final watched = rivals[idx];
      final trend = switch (watched.personality) {
        AiPersonality.expansionist => 'reportedly drilling fresh spearmen',
        AiPersonality.greedy => 'quietly taxing river caravans',
        AiPersonality.paranoid => 'reinforcing stone watchtowers along the pass',
        AiPersonality.honorable => 'seeking sworn pacts with old houses',
      };
      dispatches.add(
        AdviceItem(
          title: 'Shadow Dispatch: ${watched.name}',
          reason: 'Merchants claim their court is $trend.',
          actionHint: 'Source: Foreign Rumors • Relation ${watched.relationToPlayer}',
          severity: AdviceSeverity.opportunity,
        ),
      );
    }

    if (dispatches.isEmpty) {
      dispatches.add(
        const AdviceItem(
          title: 'Quiet Roads Across the Realm',
          reason:
              'Riders bring no urgent warnings from the marches this season.',
          actionHint: 'Source: Royal Post • All borders calm',
          severity: AdviceSeverity.strategy,
        ),
      );
    }
    return dispatches;
  }
}
