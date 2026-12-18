import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../domain/models/chronicle_event.dart';
import '../game/game_controller.dart';

class ChronicleScreen extends ConsumerWidget {
  const ChronicleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final isDark = ref.watch(darkModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chronicle & Settings'),
        actions: [
          IconButton(
            tooltip: 'Toggle Dark / Parchment Atlas',
            icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
            onPressed: () => ref.read(darkModeProvider.notifier).state = !isDark,
          ),
          IconButton(
            tooltip: 'Generate New World Seed',
            icon: const Icon(Icons.public_rounded),
            onPressed: () => ref.read(gameControllerProvider.notifier).newWorld(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          if (state.legacy.isNotEmpty) ...[
            Text('Hall of Sovereigns', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...state.legacy.map(
              (l) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.military_tech_rounded, color: SovereignColors.gold),
                  title: Text('${l.rulerName} (House ${l.dynastyName})'),
                  subtitle: Text('${l.epitaph}\n${l.yearsRuled} yrs • Peak ${l.peakProvinces} provinces'),
                  trailing: Text(
                    '${l.score}',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: SovereignColors.goldLight),
                  ),
                  isThreeLine: true,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text('Realm Chronicle', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...state.chronicles.map((ev) {
            final color = switch (ev.tone) {
              EventTone.triumph => SovereignColors.emerald,
              EventTone.danger => SovereignColors.crimson,
              EventTone.diplomacy => SovereignColors.goldLight,
              EventTone.neutral => Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
            };
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(Icons.history_edu_rounded, color: color),
                title: Text(ev.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${ev.season} ${ev.year} — ${ev.summary}'),
              ),
            );
          }),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.gavel_rounded),
              title: const Text('Open-Source Licenses'),
              subtitle: const Text('Sovereign: Ash & Crown v1.0.0 • Offline-First'),
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Sovereign: Ash & Crown',
                applicationVersion: '1.0.0',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
