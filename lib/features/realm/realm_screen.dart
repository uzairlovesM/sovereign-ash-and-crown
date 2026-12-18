import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../domain/models/kingdom.dart';
import '../game/game_controller.dart';

class RealmScreen extends ConsumerWidget {
  const RealmScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final player = state.playerKingdom;
    final owned = state.provincesOwnedBy(player.id);
    final goldNet = state.goldIncomeFor(player.id);
    final grainNet = state.grainIncomeFor(player.id) - owned.length * 8;

    return Scaffold(
      appBar: AppBar(title: const Text('Realm & Economy')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Crown Treasury & Harvest', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _Metric(label: 'Gold', value: '${player.treasury}', delta: '+$goldNet / season', color: SovereignColors.gold),
                      _Metric(
                        label: 'Grain',
                        value: '${player.grain}',
                        delta: '${grainNet >= 0 ? '+' : ''}$grainNet / season',
                        color: grainNet >= 0 ? SovereignColors.emerald : SovereignColors.crimson,
                      ),
                      _Metric(label: 'Provinces', value: '${owned.length}', delta: '+${owned.length * 55} levies', color: Colors.lightBlueAccent),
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
                  Text('Taxation Policy', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Higher taxes boost gold yield but raise province unrest every season.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<TaxLevel>(
                    segments: const [
                      ButtonSegment(value: TaxLevel.low, label: Text('Low (-4 unrest)')),
                      ButtonSegment(value: TaxLevel.balanced, label: Text('Balanced')),
                      ButtonSegment(value: TaxLevel.harsh, label: Text('Harsh (+7 unrest)')),
                    ],
                    selected: {player.taxLevel},
                    onSelectionChanged: (set) =>
                        ref.read(gameControllerProvider.notifier).setTaxLevel(set.first),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: player.treasury < 70
                        ? null
                        : () => ref.read(gameControllerProvider.notifier).holdRoyalFeast(),
                    icon: const Icon(Icons.celebration_rounded),
                    label: const Text('Hold Royal Banquet (70g • -12 Unrest, +15 Prestige)'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('Your Provinces (${owned.length})', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...owned.map(
            (p) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('${p.name}${p.isCapital ? ' ★' : ''}'),
                subtitle: Text('Gold +${p.goldYield}  •  Grain +${p.grainYield}  •  Fort Lvl ${p.fortLevel}'),
                trailing: Text(
                  'Unrest ${p.unrest}%',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: p.unrest >= 60 ? SovereignColors.crimson : SovereignColors.emerald,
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
  const _Metric({required this.label, required this.value, required this.delta, required this.color});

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
