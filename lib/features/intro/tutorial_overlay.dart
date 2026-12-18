import 'package:flutter/material.dart';

import '../../core/theme/sovereign_theme.dart';
import '../../domain/engine/v7_intelligence_engine.dart';

/// Luxury obsidian-and-gold 5-step onboarding tutorial shown on first open
/// (and re-openable anytime from the Advisor / Shell).
class TutorialOverlay extends StatefulWidget {
  const TutorialOverlay({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const TutorialOverlay(),
    );
  }

  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<TutorialOverlay> {
  int _step = 0;

  static const List<IconData> _icons = [
    Icons.map_rounded,
    Icons.account_balance_rounded,
    Icons.handshake_rounded,
    Icons.gavel_rounded,
    Icons.auto_awesome_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final steps = RoyalAdvisorEngine.tutorialSteps;
    final current = steps[_step];
    final isLast = _step == steps.length - 1;

    return Dialog(
      backgroundColor: SovereignColors.slateSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: SovereignColors.gold.withValues(alpha: 0.65),
          width: 1.4,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: SovereignColors.gold.withValues(alpha: 0.2),
                  child: Icon(
                    _icons[_step % _icons.length],
                    color: SovereignColors.goldLight,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    current.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: SovereignColors.goldLight,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              current.body,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.45,
                  ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: SovereignColors.obsidian.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: SovereignColors.gold.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 16,
                    color: SovereignColors.goldLight,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      current.tip,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: SovereignColors.goldLight,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Progress dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(steps.length, (i) {
                final active = i == _step;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active
                        ? SovereignColors.goldLight
                        : Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Skip'),
                ),
                Row(
                  children: [
                    if (_step > 0)
                      OutlinedButton(
                        onPressed: () => setState(() => _step--),
                        child: const Text('Back'),
                      ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        if (isLast) {
                          Navigator.of(context).pop();
                        } else {
                          setState(() => _step++);
                        }
                      },
                      child: Text(isLast ? 'Begin Reign' : 'Next'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
