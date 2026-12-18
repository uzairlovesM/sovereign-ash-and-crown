import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../core/widgets/coat_of_arms.dart';
import '../../domain/engine/v2_systems.dart';
import '../../domain/engine/v5_grand_expansion.dart';
import '../game/game_controller.dart';

class CourtScreen extends ConsumerStatefulWidget {
  const CourtScreen({super.key});

  @override
  ConsumerState<CourtScreen> createState() => _CourtScreenState();
}

class _CourtScreenState extends ConsumerState<CourtScreen> {
  final Set<String> _equippedArtifacts = {'crown_embers'};

  String? _artifactImage(String id) {
    return switch (id) {
      'crown_embers' => 'assets/images/crown_embers_artifact.jpg',
      'blade_valen' => 'assets/images/blade_valen_artifact.jpg',
      'sovereign_signet' => 'assets/images/compass_rose.jpg',
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameControllerProvider);
    final player = state.playerKingdom;
    final ruler = state.playerRuler;
    final epithet = V2Systems.epithetForRuler(ruler);
    final age = V5GrandExpansion.currentAge(state.year);
    final powerScore =
        ref.read(gameControllerProvider.notifier).powerScoreFor(player.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Royal Court & Vault'),
        actions: [
          FilledButton.tonalIcon(
            onPressed: () => _openHoldCourtDialog(context, state.turn),
            icon: const Icon(Icons.record_voice_over_rounded, size: 17),
            label: const Text('Hold Court'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Live AAA Royal Throne Room Hero Banner
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              alignment: Alignment.bottomLeft,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.asset(
                    'assets/images/throne_room_bg.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: SovereignColors.slateElevated,
                      child: const Center(
                        child: Icon(
                          Icons.workspace_premium_rounded,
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
                    '${age.name}  •  Year ${state.year}',
                    style: const TextStyle(
                      color: SovereignColors.goldLight,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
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
              child: Row(
                children: [
                  CoatOfArms(
                    primaryColor: Color(player.colorValue),
                    seed: player.crestSeed,
                    size: 54,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${ruler.name} $epithet',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text('House ${ruler.dynastyName} • Age ${ruler.age}'),
                        const SizedBox(height: 4),
                        Text(
                          '"${ruler.dynastyMotto}"',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                fontStyle: FontStyle.italic,
                                color: SovereignColors.goldLight,
                              ),
                        ),
                      ],
                    ),
                  ),
                  ClipOval(
                    child: Image.asset(
                      'assets/images/compass_rose.jpg',
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.explore_rounded,
                        size: 36,
                        color: SovereignColors.gold,
                      ),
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
                  Text(
                    'Crown Authority & Dread',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  _AttrRow(
                    label: 'Dread',
                    value: player.dread,
                    max: 100,
                    icon: Icons.local_fire_department_rounded,
                  ),
                  _AttrRow(
                    label: 'Power',
                    value: powerScore.clamp(0, 2000),
                    max: 2000,
                    icon: Icons.emoji_events_rounded,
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
                    'Five Sovereign Attributes',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  _AttrRow(
                    label: 'Economy',
                    value: ruler.economy,
                    max: 20,
                    icon: Icons.monetization_on_rounded,
                  ),
                  _AttrRow(
                    label: 'War',
                    value: ruler.war,
                    max: 20,
                    icon: Icons.shield_rounded,
                  ),
                  _AttrRow(
                    label: 'Intrigue',
                    value: ruler.intrigue,
                    max: 20,
                    icon: Icons.visibility_off_rounded,
                  ),
                  _AttrRow(
                    label: 'Learning',
                    value: ruler.learning,
                    max: 20,
                    icon: Icons.auto_stories_rounded,
                  ),
                  _AttrRow(
                    label: 'Diplomacy',
                    value: ruler.diplomacy,
                    max: 20,
                    icon: Icons.handshake_rounded,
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
                    'Virtue / Sin Traits & Heir',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: ruler.traits
                        .map(
                          (t) => Chip(
                            label: Text('$t • ${V5GrandExpansion.traitBonus(t)}'),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.child_care_rounded,
                      color: SovereignColors.gold,
                    ),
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
          const SizedBox(height: 14),
          Text(
            'Royal Artifacts Vault (${_equippedArtifacts.length}/${V5GrandExpansion.artifacts.length} Equipped)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...V5GrandExpansion.artifacts.map((art) {
            final eq = _equippedArtifacts.contains(art.id);
            final img = _artifactImage(art.id);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: img != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          img,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.diamond_rounded,
                            color: eq ? SovereignColors.goldLight : Colors.grey,
                          ),
                        ),
                      )
                    : Icon(
                        eq
                            ? Icons.diamond_rounded
                            : Icons.inventory_2_outlined,
                        color: eq ? SovereignColors.goldLight : Colors.grey,
                      ),
                title: Text('${art.name} [${art.rarity}]'),
                subtitle: Text('${art.slot} • ${art.bonus}'),
                trailing: FilledButton.tonal(
                  onPressed: () {
                    setState(() {
                      if (eq) {
                        _equippedArtifacts.remove(art.id);
                      } else {
                        _equippedArtifacts.add(art.id);
                      }
                    });
                  },
                  child: Text(eq ? 'Unequip' : 'Equip'),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  void _openHoldCourtDialog(BuildContext context, int turn) {
    final pet = V5GrandExpansion
        .petitions[turn % V5GrandExpansion.petitions.length];
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Court Petition: ${pet.petitioner}'),
        content: Text(pet.issue),
        actions: [
          OutlinedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${pet.denyLabel}: ${pet.denyHint}')),
              );
            },
            child: Text(pet.denyLabel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${pet.approveLabel}: ${pet.approveHint}'),
                ),
              );
            },
            child: Text(pet.approveLabel),
          ),
        ],
      ),
    );
  }
}

class _AttrRow extends StatelessWidget {
  const _AttrRow({
    required this.label,
    required this.value,
    required this.max,
    required this.icon,
  });

  final String label;
  final int value;
  final int max;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: SovereignColors.gold),
          const SizedBox(width: 10),
          SizedBox(width: 80, child: Text(label)),
          Expanded(
            child: LinearProgressIndicator(
              value: (value / max).clamp(0.0, 1.0),
              minHeight: 8,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 38,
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
