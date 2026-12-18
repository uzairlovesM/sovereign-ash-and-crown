import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../core/widgets/coat_of_arms.dart';
import '../game/game_controller.dart';

class CourtScreen extends ConsumerWidget {
  const CourtScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final player = state.playerKingdom;
    final ruler = state.playerRuler;

    return Scaffold(
      appBar: AppBar(title: const Text('Royal Court & Dynasty')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CoatOfArms(primaryColor: Color(player.colorValue), seed: player.crestSeed, size: 54),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ruler.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        Text('House ${ruler.dynastyName} • Age ${ruler.age}'),
                        const SizedBox(height: 4),
                        Text(
                          '"${ruler.dynastyMotto}"',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontStyle: FontStyle.italic,
                                color: SovereignColors.goldLight,
                              ),
                        ),
                      ],
                    ),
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
                  Text('Five Sovereign Attributes', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  _AttrRow(label: 'Economy', value: ruler.economy, icon: Icons.monetization_on_rounded),
                  _AttrRow(label: 'War', value: ruler.war, icon: Icons.shield_rounded),
                  _AttrRow(label: 'Intrigue', value: ruler.intrigue, icon: Icons.visibility_off_rounded),
                  _AttrRow(label: 'Learning', value: ruler.learning, icon: Icons.auto_stories_rounded),
                  _AttrRow(label: 'Diplomacy', value: ruler.diplomacy, icon: Icons.handshake_rounded),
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
                  Text('Traits & Heir', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: ruler.traits.map((t) => Chip(label: Text(t))).toList(),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.child_care_rounded, color: SovereignColors.gold),
                    title: Text('Heir: ${ruler.heirName ?? 'None'}'),
                    subtitle: Text(
                      ruler.heirAge != null
                          ? 'Age ${ruler.heirAge} • Inherits crown and modified traits on succession'
                          : 'No heir named yet',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttrRow extends StatelessWidget {
  const _AttrRow({required this.label, required this.value, required this.icon});

  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: SovereignColors.gold),
          const SizedBox(width: 10),
          SizedBox(width: 88, child: Text(label)),
          Expanded(
            child: LinearProgressIndicator(
              value: (value / 20).clamp(0.0, 1.0),
              minHeight: 8,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 24,
            child: Text(
              '$value',
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
