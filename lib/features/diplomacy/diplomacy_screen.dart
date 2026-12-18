import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../core/widgets/coat_of_arms.dart';
import '../../domain/engine/battle_resolver.dart';
import '../../domain/models/kingdom.dart';
import '../../domain/models/treaty.dart';
import '../../domain/models/war.dart';
import '../game/game_controller.dart';

class DiplomacyScreen extends ConsumerWidget {
  const DiplomacyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final rivals = state.kingdoms.where((k) => !k.isPlayer).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Diplomacy & Wars')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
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
            final hasTreaty = state.treaties.any((t) => t.involves(k.id) && t.involves(state.playerKingdomId));
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CoatOfArms(primaryColor: Color(k.colorValue), seed: k.crestSeed, size: 32),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(k.name, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                              Text('${k.personality.name.toUpperCase()} • $provCount provinces • Rel ${k.relationToPlayer}'),
                            ],
                          ),
                        ),
                        if (hasTreaty)
                          const Chip(label: Text('Treaty')),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => _openTreatySheet(context, k),
                          icon: const Icon(Icons.description_rounded, size: 18),
                          label: const Text('Negotiate Treaty'),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () => ref.read(gameControllerProvider.notifier).declareWar(k.id),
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
}

class _ActiveWarCard extends ConsumerWidget {
  const _ActiveWarCard({required this.war});

  final WarState war;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final prov = state.provinces.firstWhere((p) => p.id == war.targetProvinceId);
    final enemyId = war.attackerId == state.playerKingdomId ? war.defenderId : war.attackerId;
    final enemy = state.kingdoms.firstWhere((k) => k.id == enemyId);
    final playerScore = war.attackerId == state.playerKingdomId ? war.warScore : -war.warScore;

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
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text('War Score: $playerScore / 100'),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: ((playerScore + 100) / 200).clamp(0.0, 1.0),
              minHeight: 8,
              borderRadius: BorderRadius.circular(6),
            ),
            if (war.pendingBattleTitle != null) ...[
              const SizedBox(height: 10),
              Text(
                'Battle Decision: ${war.pendingBattleTitle}',
                style: const TextStyle(fontWeight: FontWeight.w700, color: SovereignColors.goldLight),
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
                      child: Text('${opt.label} [${opt.riskTag}] — ${opt.manpowerCost} manpower'),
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
  ConsumerState<_TreatyBuilderSheet> createState() => _TreatyBuilderSheetState();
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
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    'Acceptance Score: ${score.total > 0 ? '+' : ''}${score.total}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: score.willAccept ? SovereignColors.emerald : SovereignColors.crimson,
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
                    .map((f) => Chip(label: Text('${f.label}: ${f.delta >= 0 ? '+' : ''}${f.delta}')))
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
