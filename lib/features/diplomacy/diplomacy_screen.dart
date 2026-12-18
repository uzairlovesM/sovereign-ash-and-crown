import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../core/widgets/coat_of_arms.dart';
import '../../domain/engine/battle_resolver.dart';
import '../../domain/engine/v2_systems.dart';
import '../../domain/models/kingdom.dart';
import '../../domain/models/treaty.dart';
import '../../domain/models/war.dart';
import '../game/game_controller.dart';
import 'tactical_war_sheet.dart';

class DiplomacyScreen extends ConsumerWidget {
  const DiplomacyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final notifier = ref.read(gameControllerProvider.notifier);
    final rivals = state.kingdoms.where((k) => !k.isPlayer).toList();
    final ranked = List<Kingdom>.from(state.kingdoms)
      ..sort(
        (a, b) =>
            notifier.powerScoreFor(b.id).compareTo(notifier.powerScoreFor(a.id)),
      );

    return Scaffold(
      appBar: AppBar(title: const Text('Diplomacy, War & Power')),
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
                    'assets/images/battle_banner.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: SovereignColors.slateElevated,
                      child: const Center(
                        child: Icon(
                          Icons.gavel_rounded,
                          size: 48,
                          color: SovereignColors.crimson,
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
                    state.wars.isEmpty
                        ? 'Uneasy Peace  •  ${state.treaties.length} Active Treaties'
                        : '${state.wars.length} Active War(s) Across the Realm',
                    style: const TextStyle(
                      color: SovereignColors.goldLight,
                      fontWeight: FontWeight.w800,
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
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.leaderboard_rounded,
                        color: SovereignColors.gold,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Realm Power Rankings',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...List.generate(ranked.length, (i) {
                    final k = ranked[i];
                    final score = notifier.powerScoreFor(k.id);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: Text(
                              '#${i + 1}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: i == 0
                                    ? SovereignColors.goldLight
                                    : null,
                              ),
                            ),
                          ),
                          CoatOfArms(
                            primaryColor: Color(k.colorValue),
                            seed: k.crestSeed,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              k.isPlayer ? '${k.name} (YOU)' : k.name,
                              style: TextStyle(
                                fontWeight: k.isPlayer
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '$score pts',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (state.wars.isNotEmpty) ...[
            Text('Active Wars', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...state.wars.map((w) => _ActiveWarCard(war: w)),
            const SizedBox(height: 14),
          ],
          Text('Foreign Realms', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...rivals.map((k) {
            final provCount = state.provincesOwnedBy(k.id).length;
            final hasTreaty = state.treaties.any(
              (t) => t.involves(k.id) && t.involves(state.playerKingdomId),
            );
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CoatOfArms(
                          primaryColor: Color(k.colorValue),
                          seed: k.crestSeed,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                k.name,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                '${k.personality.name.toUpperCase()} • $provCount provinces • Rel ${k.relationToPlayer}',
                              ),
                            ],
                          ),
                        ),
                        if (hasTreaty) const Chip(label: Text('Treaty')),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => _openTreatySheet(context, k),
                          icon: const Icon(Icons.description_rounded, size: 18),
                          label: const Text('Treaty'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _openSpySheet(context, k),
                          icon: const Icon(
                            Icons.visibility_off_rounded,
                            size: 18,
                          ),
                          label: const Text('Espionage'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => ref
                              .read(gameControllerProvider.notifier)
                              .declareWar(k.id),
                          icon: const Icon(Icons.gavel_rounded, size: 18),
                          label: const Text('War'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  void _openTreatySheet(BuildContext context, Kingdom target) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _TreatyBuilderSheet(target: target),
    );
  }

  void _openSpySheet(BuildContext context, Kingdom target) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => _EspionageSheet(target: target),
    );
  }
}

class _EspionageSheet extends ConsumerWidget {
  const _EspionageSheet({required this.target});

  final Kingdom target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final intrigue = state.playerRuler.intrigue;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Spymaster Operations vs ${target.name}',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text('Your Ruler Intrigue: $intrigue (+${intrigue * 2}% chance)'),
            const SizedBox(height: 12),
            ...V2Systems.espionageOps.map((op) {
              final pct = ((op.baseSuccessChance + intrigue * 0.02) * 100)
                  .round()
                  .clamp(25, 95);
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(
                    Icons.visibility_off_rounded,
                    color: SovereignColors.gold,
                  ),
                  title: Text('${op.title} ($pct% chance)'),
                  subtitle: Text(op.summary),
                  trailing: FilledButton.tonal(
                    onPressed: state.playerKingdom.treasury < op.cost
                        ? null
                        : () {
                            final msg = ref
                                .read(gameControllerProvider.notifier)
                                .executeEspionage(target.id, op);
                            Navigator.of(context).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(msg)),
                            );
                          },
                    child: Text('${op.cost}g'),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _ActiveWarCard extends ConsumerWidget {
  const _ActiveWarCard({required this.war});

  final WarState war;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final prov = state.provinces.firstWhere((p) => p.id == war.targetProvinceId);
    final enemyId = war.attackerId == state.playerKingdomId
        ? war.defenderId
        : war.attackerId;
    final enemy = state.kingdoms.firstWhere((k) => k.id == enemyId);
    final playerScore =
        war.attackerId == state.playerKingdomId ? war.warScore : -war.warScore;

    return Card(
      color: SovereignColors.crimson.withValues(alpha: 0.14),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'War vs ${enemy.name} • Target: ${prov.name}',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text('War Score: $playerScore / 100'),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: ((playerScore + 100) / 200).clamp(0.0, 1.0),
              minHeight: 8,
              borderRadius: BorderRadius.circular(6),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => TacticalWarSheet.show(context, war),
              icon: const Icon(Icons.security_rounded, size: 18),
              label: const Text('Open Tactical War Room'),
            ),
            if (war.pendingBattleTitle != null) ...[
              const SizedBox(height: 10),
              Text(
                'Quick Clash: ${war.pendingBattleTitle}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: SovereignColors.goldLight,
                ),
              ),
              const SizedBox(height: 6),
              ...BattleResolver.options.map(
                (opt) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: OutlinedButton(
                    onPressed: () {
                      final res = ref
                          .read(gameControllerProvider.notifier)
                          .resolveBattleChoice(war.id, opt);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(res.narrative)),
                      );
                    },
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${opt.label} [${opt.riskTag}] — ${opt.manpowerCost} manpower',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TreatyBuilderSheet extends ConsumerStatefulWidget {
  const _TreatyBuilderSheet({required this.target});

  final Kingdom target;

  @override
  ConsumerState<_TreatyBuilderSheet> createState() =>
      _TreatyBuilderSheetState();
}

class _TreatyBuilderSheetState extends ConsumerState<_TreatyBuilderSheet> {
  final Set<TreatyClause> _selected = {TreatyClause.tradeAgreement};

  @override
  Widget build(BuildContext context) {
    final score = ref
        .read(gameControllerProvider.notifier)
        .previewTreaty(widget.target.id, _selected.toList());

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Treaty with ${widget.target.name}',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    'Acceptance Score: ${score.total > 0 ? '+' : ''}${score.total}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: score.willAccept
                          ? SovereignColors.emerald
                          : SovereignColors.crimson,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Chip(label: Text(score.willAccept ? 'Will Sign' : 'Refused')),
                ],
              ),
              const SizedBox(height: 8),
              ...TreatyClause.values.map(
                (clause) => CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: _selected.contains(clause),
                  title: Text(clause.label),
                  subtitle: Text(clause.summary),
                  onChanged: (v) {
                    setState(() {
                      if (v == true) {
                        _selected.add(clause);
                      } else {
                        _selected.remove(clause);
                      }
                    });
                  },
                ),
              ),
              const Divider(),
              Text('Score Breakdown', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: score.factors
                    .map(
                      (f) => Chip(
                        label: Text(
                          '${f.label}: ${f.delta >= 0 ? '+' : ''}${f.delta}',
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: !score.willAccept || _selected.isEmpty
                      ? null
                      : () {
                          final ok = ref
                              .read(gameControllerProvider.notifier)
                              .proposeTreaty(widget.target.id, _selected.toList());
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Treaty signed with ${widget.target.name}!'
                                    : 'Unable to sign treaty (check gold balance).',
                              ),
                            ),
                          );
                        },
                  child: const Text('Seal Treaty'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
