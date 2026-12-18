import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../core/widgets/coat_of_arms.dart';
import '../../core/widgets/stat_pill.dart';
import '../../domain/engine/map_generator.dart';
import '../../domain/engine/simulation_engine.dart';
import '../../domain/models/province.dart';
import '../game/game_controller.dart';
import 'voronoi_map_painter.dart';

class MapScreen extends ConsumerWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final isDark = ref.watch(darkModeProvider);
    final player = state.playerKingdom;
    final selected = state.selectedProvinceId == null
        ? null
        : state.provinces.firstWhere(
            (p) => p.id == state.selectedProvinceId,
            orElse: () => state.provinces.first,
          );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CoatOfArms(primaryColor: Color(player.colorValue), seed: player.crestSeed, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    player.name,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${state.season} ${state.year}  •  Turn ${state.turn}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          FilledButton.icon(
            onPressed: () => ref.read(gameControllerProvider.notifier).endTurn(),
            icon: const Icon(Icons.fast_forward_rounded, size: 18),
            label: const Text('End Turn'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                StatPill(
                  icon: Icons.monetization_on_rounded,
                  label: 'Gold',
                  value: '${player.treasury} (+${state.goldIncomeFor(player.id)})',
                  color: SovereignColors.gold,
                ),
                const SizedBox(width: 8),
                StatPill(
                  icon: Icons.grass_rounded,
                  label: 'Grain',
                  value: '${player.grain}',
                  color: SovereignColors.emerald,
                ),
                const SizedBox(width: 8),
                StatPill(
                  icon: Icons.shield_rounded,
                  label: 'Manpower',
                  value: '${player.manpower}',
                  color: Colors.lightBlueAccent,
                ),
                const SizedBox(width: 8),
                StatPill(
                  icon: Icons.auto_awesome_rounded,
                  label: 'Prestige',
                  value: '${player.prestige}',
                  color: SovereignColors.goldLight,
                ),
              ],
            ),
          ),
          Expanded(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 3.0,
              constrained: false,
              boundaryMargin: const EdgeInsets.all(120),
              child: GestureDetector(
                onTapUp: (details) {
                  final hit = VoronoiMapPainter.hitTestProvince(
                    state.provinces,
                    details.localPosition,
                  );
                  ref.read(gameControllerProvider.notifier).selectProvince(hit);
                },
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: const Size(MapGenerator.worldWidth, MapGenerator.worldHeight),
                    painter: VoronoiMapPainter(state: state, isDark: isDark),
                  ),
                ),
              ),
            ),
          ),
          if (selected != null) _ProvinceSheetCard(province: selected),
        ],
      ),
    );
  }
}

class _ProvinceSheetCard extends ConsumerWidget {
  const _ProvinceSheetCard({required this.province});

  final Province province;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final owner = state.kingdoms.firstWhere((k) => k.id == province.ownerId);
    final isOwned = owner.id == state.playerKingdomId;
    final breakdown = SimulationEngine.unrestBreakdown(province, owner);
    final fortCost = province.fortLevel * 85;

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CoatOfArms(primaryColor: Color(owner.colorValue), seed: owner.crestSeed, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${province.name}${province.isCapital ? ' ★' : ''}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${owner.name} • ${province.biome.name.toUpperCase()} • Pop ${province.population}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Text(
                  'Unrest ${province.unrest}%',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: province.unrest >= 60 ? SovereignColors.crimson : SovereignColors.emerald,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Chip(label: Text('Gold +${province.goldYield}')),
                Chip(label: Text('Grain +${province.grainYield}')),
                Chip(label: Text('Fort Lvl ${province.fortLevel}')),
                ...breakdown.map(
                  (f) => Chip(
                    label: Text('${f.label}: ${f.delta >= 0 ? '+' : ''}${f.delta}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (isOwned)
                  FilledButton.tonalIcon(
                    onPressed: province.fortLevel >= 4
                        ? null
                        : () => ref.read(gameControllerProvider.notifier).upgradeFort(province.id),
                    icon: const Icon(Icons.castle_rounded, size: 18),
                    label: Text(province.fortLevel >= 4 ? 'Max Fort' : 'Upgrade Fort (${fortCost}g)'),
                  )
                else
                  FilledButton.tonalIcon(
                    onPressed: () => ref.read(gameControllerProvider.notifier).declareWar(owner.id),
                    icon: const Icon(Icons.gavel_rounded, size: 18),
                    label: const Text('Declare War'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
