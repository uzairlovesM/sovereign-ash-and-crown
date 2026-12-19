import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../domain/engine/world_codex_buildings_units.dart';
import '../../domain/engine/world_codex_diplomacy_culture.dart';
import '../../domain/engine/world_codex_events_disasters.dart';
import '../game/game_controller.dart';
import '../game/grand_systems_controller.dart';

/// Exa-researched Progressive-Disclosure World Codex Browser.
/// Exposes all 110 interconnected v13.0 grand strategy entries cleanly across
/// 6 tabs with exact unlock clarity ("how to unlock" + "you have X / need Y").
class CodexBrowserScreen extends ConsumerWidget {
  const CodexBrowserScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(gameControllerProvider);
    final sys = ref.watch(grandSystemsProvider);
    final playerGold = game.playerKingdom.treasury;

    return DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Grand World Codex (110)'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Buildings (24)'),
              Tab(text: 'Units (12)'),
              Tab(text: 'Trade (6)'),
              Tab(text: 'Diplomacy (20)'),
              Tab(text: 'Offices (12)'),
              Tab(text: 'Disasters & Lore (36)'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // 1. Buildings (24)
            ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: WorldCodexBuildingsUnits.buildings.length,
              itemBuilder: (context, i) {
                final b = WorldCodexBuildingsUnits.buildings[i];
                final techOk = b.requiresTechId == null ||
                    sys.unlockedTech.contains(b.requiresTechId);
                final goldOk = playerGold >= b.goldCost;
                final ready = techOk && goldOk;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: ready
                          ? SovereignColors.emerald
                          : SovereignColors.gold.withValues(alpha: 0.28),
                    ),
                  ),
                  child: ListTile(
                    leading: Icon(
                      ready ? Icons.check_circle_outline_rounded : Icons.lock_outline_rounded,
                      color: ready ? SovereignColors.emerald : SovereignColors.gold,
                    ),
                    title: Text('[${b.category.name.toUpperCase()}] ${b.name}'),
                    subtitle: Text(
                      '${b.effect}\nCost: ${b.goldCost}g (you have ${playerGold}g) • ${b.buildDays} days'
                      '${b.requiresTechId != null ? ' • Tech: ${b.requiresTechId}' : ''}',
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
            // 2. Military Units (12)
            ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: WorldCodexBuildingsUnits.units.length,
              itemBuilder: (context, i) {
                final u = WorldCodexBuildingsUnits.units[i];
                final unlocked = u.requiresTechId == null ||
                    sys.unlockedTech.contains(u.requiresTechId);
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(
                      unlocked ? Icons.shield_rounded : Icons.lock_rounded,
                      color: unlocked ? SovereignColors.goldLight : Colors.grey,
                    ),
                    title: Text('[${u.arm.name.toUpperCase()}] ${u.name}'),
                    subtitle: Text(
                      'Fire ${u.firePower} • Shock ${u.shockPower} • Morale ${u.morale}\n'
                      'Recruit ${u.recruitCost}g • Upkeep ${u.monthlyUpkeep}g/mo'
                      '${u.requiresTechId != null ? ' • Requires: ${u.requiresTechId}' : ''}',
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
            // 3. Trade Nodes (6)
            ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: WorldCodexBuildingsUnits.tradeNodes.length,
              itemBuilder: (context, i) {
                final n = WorldCodexBuildingsUnits.tradeNodes[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(
                      Icons.swap_horiz_rounded,
                      color: SovereignColors.goldLight,
                    ),
                    title: Text(n.name),
                    subtitle: Text(
                      'Base Value: ${n.baseValue}g • Good: ${n.specialtyGood}\n'
                      'Flows → ${n.downstreamNodeId ?? "End Node (Collect)"}',
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
            // 4. Diplomatic Actions (20)
            ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: WorldCodexDiplomacyCulture.diplomaticActions.length,
              itemBuilder: (context, i) {
                final d = WorldCodexDiplomacyCulture.diplomaticActions[i];
                final unlocked = d.requiresTechId == null ||
                    sys.unlockedTech.contains(d.requiresTechId);
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(
                      unlocked ? Icons.handshake_rounded : Icons.lock_rounded,
                      color: unlocked ? SovereignColors.emerald : Colors.grey,
                    ),
                    title: Text('[${d.category.name.toUpperCase()}] ${d.name}'),
                    subtitle: Text(
                      '${d.summary}${d.goldCost > 0 ? ' (${d.goldCost}g)' : ''}'
                      '${d.requiresTechId != null ? ' • Tech: ${d.requiresTechId}' : ''}',
                    ),
                  ),
                );
              },
            ),
            // 5. Court Offices (12)
            ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: WorldCodexDiplomacyCulture.courtOffices.length,
              itemBuilder: (context, i) {
                final o = WorldCodexDiplomacyCulture.courtOffices[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(
                      Icons.badge_rounded,
                      color: SovereignColors.gold,
                    ),
                    title: Text(o.title),
                    subtitle: Text('${o.effect} • Salary ${o.monthlySalary}g/mo'),
                  ),
                );
              },
            ),
            // 6. Disasters (10) + Traditions (12) + Era Sparks (14) = 36
            ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Text(
                  'Realm Disasters (10)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                ...WorldCodexEventsDisasters.disasters.map(
                  (ds) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(
                        Icons.warning_amber_rounded,
                        color: SovereignColors.crimson,
                      ),
                      title: Text(ds.name),
                      subtitle: Text(
                        'Trigger: ${ds.trigger}\nPenalty: ${ds.penalty}\nEnd: ${ds.endCondition}',
                      ),
                      isThreeLine: true,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Cultural Traditions (12)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                ...WorldCodexDiplomacyCulture.traditions.map(
                  (tr) => Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      leading: const Icon(
                        Icons.auto_awesome_rounded,
                        color: SovereignColors.goldLight,
                      ),
                      title: Text(tr.name),
                      subtitle: Text(tr.bonus),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Era Historical Event Sparks (14)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                ...WorldCodexEventsDisasters.eventSparks.map(
                  (sp) => Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      leading: const Icon(Icons.history_edu_rounded),
                      title: Text('Era ${sp.eraIndex + 1}: ${sp.title}'),
                      subtitle: Text(sp.hook),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
