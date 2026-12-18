import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../domain/engine/v6_replayability_engine.dart';
import '../../domain/models/chronicle_event.dart';
import '../game/game_controller.dart';

class ChronicleScreen extends ConsumerStatefulWidget {
  const ChronicleScreen({super.key});

  @override
  ConsumerState<ChronicleScreen> createState() => _ChronicleScreenState();
}

class _ChronicleScreenState extends ConsumerState<ChronicleScreen> {
  CampaignDifficulty _difficulty = CampaignDifficulty.sovereign;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameControllerProvider);
    final isDark = ref.watch(darkModeProvider);
    final player = state.playerKingdom;
    final profile = V6ReplayabilityEngine.generateProfile(state.seed);
    final ownedCount = state.provincesOwnedBy(player.id).length;
    final treatyCount =
        state.treaties.where((t) => t.involves(player.id)).length;

    final achievements = [
      (title: 'First Expansion', unlocked: ownedCount >= 6, icon: Icons.flag_rounded),
      (title: 'Merchant Prince', unlocked: player.treasury >= 600, icon: Icons.monetization_on_rounded),
      (title: 'Iron Fist', unlocked: player.dread >= 40, icon: Icons.gavel_rounded),
      (title: 'Peacemaker', unlocked: treatyCount >= 2, icon: Icons.handshake_rounded),
      (title: 'Veteran Crown', unlocked: state.turn >= 12, icon: Icons.workspace_premium_rounded),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chronicle, Pattern & Saves'),
        actions: [
          IconButton(
            tooltip: 'Toggle Dark / Parchment Atlas',
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            onPressed: () =>
                ref.read(darkModeProvider.notifier).state = !isDark,
          ),
          IconButton(
            tooltip: 'Custom World Seed',
            icon: const Icon(Icons.pin_rounded),
            onPressed: () => _openSeedDialog(context, ref),
          ),
          IconButton(
            tooltip: 'Generate New Unique World',
            icon: const Icon(Icons.public_rounded),
            onPressed: () =>
                ref.read(gameControllerProvider.notifier).newWorld(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              alignment: Alignment.bottomLeft,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.asset(
                    'assets/images/war_council_banner.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: SovereignColors.slateElevated,
                      child: const Center(
                        child: Icon(
                          Icons.shield_rounded,
                          size: 48,
                          color: SovereignColors.gold,
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.85),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Text(
                    'Seed #${state.seed}  •  ${profile.scenario.name}  •  ${state.year}',
                    style: const TextStyle(
                      color: SovereignColors.goldLight,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Unique Per-Player Campaign Pattern (v6.0)
          Card(
            color: SovereignColors.gold.withValues(alpha: 0.12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: SovereignColors.goldLight,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Unique Campaign Pattern',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Scenario: ${profile.scenario.name} — ${profile.scenario.premise}',
                  ),
                  Text(
                    'Doctrine: ${profile.doctrine.name} (${profile.doctrine.bonus})',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: profile.mutators
                        .map(
                          (m) => Chip(
                            label: Text('[${m.tag}] ${m.name}'),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<CampaignDifficulty>(
                    initialValue: _difficulty,
                    decoration: const InputDecoration(
                      labelText: 'Campaign Difficulty',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: CampaignDifficulty.values
                        .map(
                          (d) => DropdownMenuItem(
                            value: d,
                            child: Text('${d.label} — ${d.summary}'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _difficulty = v);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // 3 Dynamic Old World-Style Ambitions
          Text(
            'Dynamic Royal Ambitions (3 Drawn This Run)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...profile.ambitions.map((amb) {
            final done = V6ReplayabilityEngine.isAmbitionComplete(amb, state);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  done ? Icons.check_circle_rounded : Icons.track_changes_rounded,
                  color: done ? SovereignColors.emerald : SovereignColors.gold,
                ),
                title: Text('Tier ${amb.tier}: ${amb.title}'),
                subtitle: Text(
                  '${amb.goalText}  •  +${amb.legitimacyReward} Legitimacy',
                ),
                trailing: done
                    ? const Chip(label: Text('Complete'))
                    : const Chip(label: Text('Active')),
              ),
            );
          }),
          const SizedBox(height: 12),
          // 3-Slot Campaign Save Manager
          Text(
            'Campaign Save Slots',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Row(
            children: ['slot_1', 'slot_2', 'slot_3'].map((slot) {
              final label = slot.replaceAll('_', ' ').toUpperCase();
              return Expanded(
                child: Card(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.tonal(
                            onPressed: () async {
                              final ok = await ref
                                  .read(gameControllerProvider.notifier)
                                  .saveToSlot(slot);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok ? 'Saved to $label!' : 'Save failed.',
                                  ),
                                ),
                              );
                            },
                            child: const Text(
                              'Save',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () async {
                              final ok = await ref
                                  .read(gameControllerProvider.notifier)
                                  .loadFromSlot(slot);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? 'Loaded $label!'
                                        : 'No save found in $label.',
                                  ),
                                ),
                              );
                            },
                            child: const Text(
                              'Load',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Text(
            'Dynasty Achievements',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: achievements.map((a) {
              return Chip(
                avatar: Icon(
                  a.icon,
                  size: 16,
                  color: a.unlocked ? SovereignColors.goldLight : Colors.grey,
                ),
                label: Text(
                  a.title,
                  style: TextStyle(
                    fontWeight: a.unlocked ? FontWeight.w700 : FontWeight.w400,
                    color: a.unlocked ? SovereignColors.goldLight : null,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          if (state.legacy.isNotEmpty) ...[
            Text(
              'Hall of Sovereigns',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ...state.legacy.map(
              (l) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(
                    Icons.military_tech_rounded,
                    color: SovereignColors.gold,
                  ),
                  title: Text('${l.rulerName} (House ${l.dynastyName})'),
                  subtitle: Text(
                    '${l.epitaph}\n${l.yearsRuled} yrs • Peak ${l.peakProvinces} provinces',
                  ),
                  trailing: Text(
                    '${l.score}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: SovereignColors.goldLight,
                    ),
                  ),
                  isThreeLine: true,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            'Realm Chronicle',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...state.chronicles.map((ev) {
            final color = switch (ev.tone) {
              EventTone.triumph => SovereignColors.emerald,
              EventTone.danger => SovereignColors.crimson,
              EventTone.diplomacy => SovereignColors.goldLight,
              EventTone.neutral =>
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
            };
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(Icons.history_edu_rounded, color: color),
                title: Text(
                  ev.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${ev.season} ${ev.year} — ${ev.summary}'),
              ),
            );
          }),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.gavel_rounded),
              title: const Text('Open-Source Licenses'),
              subtitle: const Text(
                'Sovereign: Ash & Crown v6.0 • Endless Replayability',
              ),
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Sovereign: Ash & Crown',
                applicationVersion: '6.0.0',
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openSeedDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enter Custom World Seed'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: 'e.g. 777420',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null) {
                ref.read(gameControllerProvider.notifier).newWorld(parsed);
              }
              Navigator.of(ctx).pop();
            },
            child: const Text('Generate'),
          ),
        ],
      ),
    );
  }
}
