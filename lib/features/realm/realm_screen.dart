import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../domain/engine/v2_systems.dart';
import '../../domain/engine/v5_grand_expansion.dart';
import '../../domain/models/kingdom.dart';
import '../game/game_controller.dart';

class RealmScreen extends ConsumerStatefulWidget {
  const RealmScreen({super.key});

  @override
  ConsumerState<RealmScreen> createState() => _RealmScreenState();
}

class _RealmScreenState extends ConsumerState<RealmScreen> {
  final Set<String> _unlockedLaws = {};
  final Set<String> _builtMonuments = {};
  final Set<String> _hiredMercs = {};
  final Map<CouncilRole, int> _councilLevels = {
    for (final role in CouncilRole.values) role: 1,
  };

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameControllerProvider);
    final player = state.playerKingdom;
    final owned = state.provincesOwnedBy(player.id);
    final goldNet = state.goldIncomeFor(player.id);
    final grainNet = state.grainIncomeFor(player.id) - owned.length * 8;
    final avgUnrest = owned.isEmpty
        ? 0
        : (owned.fold<int>(0, (s, p) => s + p.unrest) / owned.length).round();

    return Scaffold(
      appBar: AppBar(title: const Text('Realm, Wonders & Armies')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Live AAA Royal Treasury Vault Hero Banner
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              alignment: Alignment.bottomLeft,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.asset(
                    'assets/images/realm_treasury.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: SovereignColors.slateElevated,
                      child: const Center(
                        child: Icon(
                          Icons.account_balance_rounded,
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
                    'Royal Exchequer  •  ${player.treasury}g (+$goldNet/season)',
                    style: const TextStyle(
                      color: SovereignColors.goldLight,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Crown Treasury & Health',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _Metric(
                        label: 'Gold',
                        value: '${player.treasury}',
                        delta: '+$goldNet / season',
                        color: SovereignColors.gold,
                      ),
                      _Metric(
                        label: 'Grain',
                        value: '${player.grain}',
                        delta: '${grainNet >= 0 ? '+' : ''}$grainNet / season',
                        color: grainNet >= 0
                            ? SovereignColors.emerald
                            : SovereignColors.crimson,
                      ),
                      _Metric(
                        label: 'Avg Unrest',
                        value: '$avgUnrest%',
                        delta: 'Dread ${player.dread}',
                        color: avgUnrest >= 50
                            ? SovereignColors.crimson
                            : SovereignColors.goldLight,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Taxation & Royal Decrees',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Higher taxes boost gold yield but raise province unrest every season.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<TaxLevel>(
                    segments: const [
                      ButtonSegment(value: TaxLevel.low, label: Text('Low (-4)')),
                      ButtonSegment(
                        value: TaxLevel.balanced,
                        label: Text('Balanced'),
                      ),
                      ButtonSegment(
                        value: TaxLevel.harsh,
                        label: Text('Harsh (+7)'),
                      ),
                    ],
                    selected: {player.taxLevel},
                    onSelectionChanged: (set) => ref
                        .read(gameControllerProvider.notifier)
                        .setTaxLevel(set.first),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: player.treasury < 70
                            ? null
                            : () => ref
                                .read(gameControllerProvider.notifier)
                                .holdRoyalFeast(),
                        icon: const Icon(Icons.celebration_rounded, size: 18),
                        label: const Text('Royal Banquet (70g)'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          ref
                              .read(gameControllerProvider.notifier)
                              .punishRebels(pardon: true);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Royal Amnesty granted (-14 unrest, +6 relations, -8 dread).',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.verified_user_rounded, size: 18),
                        label: const Text('Pardon Rebels'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          ref
                              .read(gameControllerProvider.notifier)
                              .punishRebels(pardon: false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Traitors executed (+18 dread, -8 unrest, -8 relations).',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.gavel_rounded, size: 18),
                        label: const Text('Execute Traitors'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Great Monuments & Wonders (${_builtMonuments.length}/${V5GrandExpansion.monuments.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...V5GrandExpansion.monuments.map((m) {
            final built = _builtMonuments.contains(m.id);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  built
                      ? Icons.account_balance_rounded
                      : Icons.construction_rounded,
                  color: built ? SovereignColors.goldLight : Colors.grey,
                ),
                title: Text('[${m.tierLabel}] ${m.name}'),
                subtitle: Text(m.bonus),
                trailing: built
                    ? const Chip(label: Text('Built'))
                    : FilledButton.tonal(
                        onPressed: player.treasury < m.goldCost
                            ? null
                            : () {
                                setState(() => _builtMonuments.add(m.id));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Wonder raised: ${m.name}!'),
                                  ),
                                );
                              },
                        child: Text('${m.goldCost}g'),
                      ),
              ),
            );
          }),
          const SizedBox(height: 14),
          Text(
            'Mercenary Companies (${_hiredMercs.length}/${V5GrandExpansion.mercenaries.length} Hired)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...V5GrandExpansion.mercenaries.map((mc) {
            final hired = _hiredMercs.contains(mc.id);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  Icons.security_rounded,
                  color: hired ? SovereignColors.emerald : SovereignColors.crimson,
                ),
                title: Text('${mc.name} (+${mc.manpowerBoost} troops)'),
                subtitle: Text('${mc.origin} • ${mc.warNote}'),
                trailing: hired
                    ? const Chip(label: Text('Active'))
                    : FilledButton.tonal(
                        onPressed: player.treasury < mc.cost
                            ? null
                            : () {
                                setState(() => _hiredMercs.add(mc.id));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${mc.name} joined your war banner!',
                                    ),
                                  ),
                                );
                              },
                        child: Text('${mc.cost}g'),
                      ),
              ),
            );
          }),
          const SizedBox(height: 14),
          Text(
            'Royal Council (4 Seats)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...CouncilRole.values.map((role) {
            final lvl = _councilLevels[role] ?? 1;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: SovereignColors.gold.withValues(alpha: 0.2),
                  child: Text(
                    'L$lvl',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                title: Text(
                  role.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(role.bonusLabel),
                trailing: FilledButton.tonal(
                  onPressed: lvl >= 5
                      ? null
                      : () {
                          setState(() => _councilLevels[role] = lvl + 1);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${role.title} promoted to Level ${lvl + 1}!',
                              ),
                            ),
                          );
                        },
                  child: Text(lvl >= 5 ? 'MAX' : 'Promote'),
                ),
              ),
            );
          }),
          const SizedBox(height: 14),
          Text(
            'Royal Laws & Tech Tree (${V2Systems.laws.length} Laws)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...V2Systems.laws.map((law) {
            final unlocked = _unlockedLaws.contains(law.id);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  unlocked
                      ? Icons.check_circle_rounded
                      : Icons.lock_outline_rounded,
                  color:
                      unlocked ? SovereignColors.emerald : SovereignColors.gold,
                ),
                title: Text('[${law.branch}] ${law.title}'),
                subtitle: Text(law.effect),
                trailing: unlocked
                    ? const Chip(label: Text('Enacted'))
                    : FilledButton.tonal(
                        onPressed: player.prestige < law.prestigeCost
                            ? null
                            : () {
                                setState(() => _unlockedLaws.add(law.id));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Law enacted: ${law.title}!'),
                                  ),
                                );
                              },
                        child: Text('${law.prestigeCost} Prestige'),
                      ),
              ),
            );
          }),
          const SizedBox(height: 14),
          Text(
            'Your Provinces & Trade Goods (${owned.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...owned.map(
            (p) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('${p.name}${p.isCapital ? ' ★' : ''}'),
                subtitle: Text(
                  '${V5GrandExpansion.tradeGoodForProvince(p.id)} • Gold +${p.goldYield} • Grain +${p.grainYield} • Fort Lvl ${p.fortLevel}',
                ),
                trailing: Text(
                  'Unrest ${p.unrest}%',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: p.unrest >= 60
                        ? SovereignColors.crimson
                        : SovereignColors.emerald,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.delta,
    required this.color,
  });

  final String label;
  final String value;
  final String delta;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: color,
              ),
        ),
        Text(delta, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
