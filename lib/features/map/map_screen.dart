import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../core/widgets/coat_of_arms.dart';
import '../../core/widgets/stat_pill.dart';
import '../../domain/engine/map_generator.dart';
import '../../domain/engine/simulation_engine.dart';
import '../../domain/engine/v2_systems.dart';
import '../../domain/engine/v7_intelligence_engine.dart';
import '../../domain/models/province.dart';
import '../game/game_controller.dart';
import '../intro/tutorial_overlay.dart';
import 'voronoi_map_painter.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen>
    with SingleTickerProviderStateMixin {
  MapMode _mapMode = MapMode.political;
  late final AnimationController _pulseController;
  Timer? _autoTimer;
  int _lastStoryTurn = -1;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _toggleAutoAdvance() {
    if (_autoTimer != null) {
      setState(() {
        _autoTimer?.cancel();
        _autoTimer = null;
      });
      return;
    }
    setState(() {
      _autoTimer = Timer.periodic(const Duration(milliseconds: 1400), (_) {
        if (!mounted) return;
        final before = ref.read(gameControllerProvider);
        ref.read(gameControllerProvider.notifier).endTurn();
        final after = ref.read(gameControllerProvider);
        final victory = V2Systems.evaluateVictory(after);
        final newWar = after.wars.length > before.wars.length;
        final storyDue =
            after.turn > 0 && after.turn % 4 == 0 && after.turn != _lastStoryTurn;
        if (victory.achieved || newWar || storyDue) {
          _autoTimer?.cancel();
          setState(() => _autoTimer = null);
          if (storyDue) {
            _lastStoryTurn = after.turn;
            _showStorylineModal(after.turn);
          }
        }
      });
    });
  }

  void _manualEndTurn() {
    ref.read(gameControllerProvider.notifier).endTurn();
    final after = ref.read(gameControllerProvider);
    if (after.turn > 0 && after.turn % 4 == 0 && after.turn != _lastStoryTurn) {
      _lastStoryTurn = after.turn;
      _showStorylineModal(after.turn);
    }
  }

  void _openDispatchesSheet() {
    final state = ref.read(gameControllerProvider);
    final items = RoyalAdvisorEngine.analyze(state);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          children: [
            Row(
              children: [
                const Icon(
                  Icons.mark_email_unread_rounded,
                  color: SovereignColors.goldLight,
                ),
                const SizedBox(width: 8),
                Text(
                  'Court Whispers & Dispatches',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...items.map((item) {
              final tint = switch (item.severity) {
                AdviceSeverity.critical => SovereignColors.crimson,
                AdviceSeverity.opportunity => SovereignColors.emerald,
                AdviceSeverity.strategy => SovereignColors.goldLight,
              };
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: tint,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(item.reason),
                      const SizedBox(height: 6),
                      Text(
                        item.actionHint,
                        style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                              color: SovereignColors.goldLight,
                            ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showStorylineModal(int turn) {
    final state = ref.read(gameControllerProvider);
    final card = V2Systems.pickStoryForTurn(turn, state.playerRuler);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.auto_stories_rounded, color: SovereignColors.gold),
            const SizedBox(width: 8),
            Expanded(child: Text(card.title)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(card.body),
            const SizedBox(height: 14),
            ...card.choices.map(
              (ch) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      ref
                          .read(gameControllerProvider.notifier)
                          .applyStoryChoice(card.title, ch);
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Applied — ${ch.label}: ${ch.hint}'),
                        ),
                      );
                    },
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${ch.label}${ch.statCheckLabel != null ? ' [${ch.statCheckLabel}]' : ''}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            ch.hint,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameControllerProvider);
    final isDark = ref.watch(darkModeProvider);
    final player = state.playerKingdom;
    final victory = V2Systems.evaluateVictory(state);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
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
            CoatOfArms(
              primaryColor: Color(player.colorValue),
              seed: player.crestSeed,
              size: 24,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    player.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${state.season} ${state.year} • T${state.turn}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Royal Guide / Tutorial',
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () => TutorialOverlay.show(context),
          ),
          IconButton(
            tooltip: 'Court Whispers & Dispatches',
            icon: const Icon(
              Icons.mark_email_unread_rounded,
              color: SovereignColors.goldLight,
            ),
            onPressed: _openDispatchesSheet,
          ),
          IconButton(
            tooltip: _autoTimer != null
                ? 'Pause Auto-Advance'
                : 'Auto-Advance Seasons',
            icon: Icon(
              _autoTimer != null
                  ? Icons.pause_circle_filled_rounded
                  : Icons.play_circle_filled_rounded,
              color: _autoTimer != null ? SovereignColors.goldLight : null,
            ),
            onPressed: _toggleAutoAdvance,
          ),
          FilledButton(
            onPressed: _manualEndTurn,
            child: const Text('Next'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          if (victory.achieved)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: SovereignColors.gold.withValues(alpha: 0.22),
              child: Row(
                children: [
                  const Icon(
                    Icons.emoji_events_rounded,
                    color: SovereignColors.goldLight,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${victory.title} — ${victory.summary}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                StatPill(
                  icon: Icons.monetization_on_rounded,
                  label: 'Gold',
                  value:
                      '${player.treasury} (+${state.goldIncomeFor(player.id)})',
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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: Row(
              children: MapMode.values.map((mode) {
                final active = _mapMode == mode;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(mode.label),
                    selected: active,
                    onSelected: (_) => setState(() => _mapMode = mode),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: InteractiveViewer(
              minScale: 0.45,
              maxScale: 3.2,
              constrained: false,
              boundaryMargin: const EdgeInsets.all(140),
              child: GestureDetector(
                onTapUp: (details) {
                  final hit = VoronoiMapPainter.hitTestProvince(
                    state.provinces,
                    details.localPosition,
                  );
                  ref.read(gameControllerProvider.notifier).selectProvince(hit);
                },
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) => RepaintBoundary(
                    child: CustomPaint(
                      size: const Size(
                        MapGenerator.worldWidth,
                        MapGenerator.worldHeight,
                      ),
                      painter: VoronoiMapPainter(
                        state: state,
                        isDark: isDark,
                        mapMode: _mapMode,
                        pulse: disableAnim ? 0.35 : _pulseController.value,
                      ),
                    ),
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
                CoatOfArms(
                  primaryColor: Color(owner.colorValue),
                  seed: owner.crestSeed,
                  size: 28,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${province.name}${province.isCapital ? ' ★' : ''}',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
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
                    color: province.unrest >= 60
                        ? SovereignColors.crimson
                        : SovereignColors.emerald,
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
                    label: Text(
                      '${f.label}: ${f.delta >= 0 ? '+' : ''}${f.delta}',
                    ),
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
                        : () => ref
                            .read(gameControllerProvider.notifier)
                            .upgradeFort(province.id),
                    icon: const Icon(Icons.castle_rounded, size: 18),
                    label: Text(
                      province.fortLevel >= 4
                          ? 'Max Fort'
                          : 'Upgrade Fort (${fortCost}g)',
                    ),
                  )
                else
                  FilledButton.tonalIcon(
                    onPressed: () => ref
                        .read(gameControllerProvider.notifier)
                        .declareWar(owner.id),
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
