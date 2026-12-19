import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../domain/engine/grand_ai_and_math.dart';
import '../game/game_controller.dart';
import '../game/grand_systems_controller.dart';
import 'codex_browser_screen.dart';

/// Unified Grand Strategy Systems Hub:
/// - Real Daily Clock (1s = 1 day at 1x, Pause / 1x / 2x / 5x)
/// - Era I–IV progression with real tech & year gates
/// - 12-node Prerequisite-Gated Research Tree with live progress & ETA
/// - Multi-Army Recruit / March / Disband Command Desk
/// - Unified EconomyMath monthly ledger preview
/// - 5-Slot SHA-256 Verified Saves (Android/data/<pkg>/files/saves/)
/// - Direct 1-tap gateway to the 110-entry Grand World Codex
class ResearchAndArmiesScreen extends ConsumerStatefulWidget {
  const ResearchAndArmiesScreen({super.key});

  @override
  ConsumerState<ResearchAndArmiesScreen> createState() =>
      _ResearchAndArmiesScreenState();
}

class _ResearchAndArmiesScreenState
    extends ConsumerState<ResearchAndArmiesScreen> {
  Timer? _clockTimer;

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  void _setClockSpeed(int speed) {
    _clockTimer?.cancel();
    _clockTimer = null;
    ref.read(grandSystemsProvider.notifier).setSpeed(speed);
    if (speed > 0) {
      _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        ref.read(grandSystemsProvider.notifier).tickDays(speed);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = ref.watch(gameControllerProvider);
    final sys = ref.watch(grandSystemsProvider);
    final notifier = ref.read(grandSystemsProvider.notifier);
    final ledger = EconomyMath.computeMonthlyLedger(
      state: game,
      kingdom: game.playerKingdom,
      ruler: game.playerRuler,
      armies: sys.armies,
      unlockedTech: sys.unlockedTech,
    );

    final ownedProvs = game.provincesOwnedBy(game.playerKingdomId);

    return Scaffold(
      appBar: AppBar(
        title: Text(sys.clock.formatted),
        actions: [
          for (final sp in const [0, 1, 2, 5])
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: ChoiceChip(
                label: Text(sp == 0 ? '⏸' : '${sp}x'),
                selected: sys.speed == sp,
                onSelected: (_) => _setClockSpeed(sp),
              ),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // 1-tap Grand World Codex Gateway (110 entries)
          Card(
            color: SovereignColors.slateElevated,
            child: ListTile(
              leading: const Icon(
                Icons.menu_book_rounded,
                color: SovereignColors.goldLight,
              ),
              title: const Text(
                'Grand World Codex (110 Entries)',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: const Text(
                '24 Buildings • 12 Units • 6 Trade Nodes • 20 Dip • 12 Offices • Disasters',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CodexBrowserScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          // Historical Era Progression Card
          Card(
            color: SovereignColors.gold.withValues(alpha: 0.14),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sys.era.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: SovereignColors.goldLight,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(sys.era.bonus),
                  Text(
                    'Unlocks: ${sys.era.unlocks}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Unified Exact EconomyMath Monthly Ledger
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Monthly Ledger (Exact Math)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Chip(label: Text('Tax +${ledger.taxIncome.toStringAsFixed(1)}')),
                      Chip(label: Text('Trade +${ledger.tradeIncome.toStringAsFixed(1)}')),
                      Chip(label: Text('Forts -${ledger.fortUpkeep.toStringAsFixed(1)}')),
                      Chip(label: Text('Armies -${ledger.armyUpkeep.toStringAsFixed(1)}')),
                      Chip(label: Text('Net ${ledger.netGold >= 0 ? '+' : ''}${ledger.netGold.toStringAsFixed(1)}g')),
                      Chip(label: Text('Grain ${ledger.netGrain >= 0 ? '+' : ''}${ledger.netGrain.toStringAsFixed(1)}')),
                      Chip(label: Text('Research +${ledger.dailyResearch.toStringAsFixed(1)}/day')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Multiple Armies Command Desk
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Royal Armies (${sys.armies.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              FilledButton.tonalIcon(
                onPressed: ownedProvs.isEmpty
                    ? null
                    : () => notifier.recruitArmy(ownedProvs.first.id, 450),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Raise Army (450)'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...sys.armies.map((army) {
            final prov = game.provinces.firstWhere(
              (p) => p.id == army.provinceId,
              orElse: () => game.provinces.first,
            );
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          army.name,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${army.troops} troops • Morale ${army.morale}%',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ],
                    ),
                    Text(
                      'Stationed: ${prov.name} • Upkeep ${army.monthlyUpkeep.toStringAsFixed(1)}g/mo',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        if (prov.neighborIds.isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: () => notifier.moveArmy(
                              army.id,
                              prov.neighborIds.first,
                            ),
                            icon: const Icon(
                              Icons.directions_walk_rounded,
                              size: 16,
                            ),
                            label: const Text('March Neighbor'),
                          ),
                        if (sys.armies.length > 1)
                          TextButton(
                            onPressed: () => notifier.disbandArmy(army.id),
                            child: const Text('Disband'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 14),
          // Prerequisite-Gated Research Tree (12 Techs)
          Text(
            'Research Tree (${sys.unlockedTech.length}/${ResearchTree.nodes.length} Unlocked)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...ResearchTree.nodes.map((node) {
            final unlocked = sys.unlockedTech.contains(node.id);
            final isActive = sys.activeTechId == node.id;
            final canStart = ResearchTree.canResearch(node, sys.unlockedTech);
            final pct = isActive
                ? (sys.researchProgress / node.researchCost).clamp(0.0, 1.0)
                : (unlocked ? 1.0 : 0.0);
            final etaDays = isActive && ledger.dailyResearch > 0
                ? ((node.researchCost - sys.researchProgress) /
                        ledger.dailyResearch)
                    .ceil()
                : 0;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '[T${node.tier} ${node.branch.name.toUpperCase()}] ${node.name}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (unlocked)
                          const Chip(label: Text('Unlocked'))
                        else if (isActive)
                          Chip(label: Text('~$etaDays days'))
                        else
                          FilledButton.tonal(
                            onPressed: canStart
                                ? () => notifier.startResearch(node.id)
                                : null,
                            child: Text(canStart ? 'Research' : 'Locked'),
                          ),
                      ],
                    ),
                    Text(
                      '${node.effect}${node.requiresId != null ? ' • Requires: ${node.requiresId}' : ''}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (isActive || unlocked) ...[
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: pct,
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 14),
          // Verified SHA-256 External Storage Save Slots
          Text(
            'Verified Saves (Android/data/<pkg>/files/saves/)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          if (sys.lastSaveStatus != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                sys.lastSaveStatus!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: SovereignColors.emerald,
                    ),
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['slot_1', 'slot_2', 'slot_3', 'slot_4', 'slot_5']
                .map(
                  (slot) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FilledButton.tonal(
                        onPressed: () => notifier.saveVerifiedSlot(slot),
                        child: Text('Save $slot'),
                      ),
                      const SizedBox(width: 4),
                      OutlinedButton(
                        onPressed: () => notifier.loadVerifiedSlot(slot),
                        child: const Text('Verify'),
                      ),
                    ],
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}
