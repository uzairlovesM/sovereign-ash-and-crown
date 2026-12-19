import 'package:flutter/material.dart';

import '../../domain/engine/hybrid_world_systems.dart';
import '../../domain/engine/hybrid_world_tick.dart';
import '../../domain/models/game_state.dart';

/// Obsidian & Gold modal showing live dynamic commodity prices, continental
/// inflation rate, active multi-phase sieges, and cut-off supply alerts.
class MarketEconomySheet extends StatelessWidget {
  const MarketEconomySheet({
    super.key,
    required this.state,
    this.snapshot,
  });

  final GameState state;
  final HybridWorldSnapshot? snapshot;

  static Future<void> show(
    BuildContext context,
    GameState state, {
    HybridWorldSnapshot? snapshot,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14110D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.78,
        child: MarketEconomySheet(state: state, snapshot: snapshot),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD4AF37);
    const ink = Color(0xFFEDE2CC);
    const muted = Color(0xFFAA9C82);

    final snap = snapshot ?? HybridWorldTickEngine.snapshotFor(state);
    final inflationPct = (snap.market.inflationRate * 100).toStringAsFixed(1);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: gold.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.balance_outlined, color: gold, size: 22),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'World Market & Logistics',
                    style: TextStyle(
                      color: ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF282016),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: gold.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    'Inflation $inflationPct%',
                    style: const TextStyle(
                      color: gold,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                children: [
                  ...MarketGood.values.map((good) {
                    final price = snap.market.priceOf(good);
                    final pct = ((price / good.basePrice) - 1.0) * 100;
                    final high = pct >= 8;
                    final low = pct <= -5;
                    final deltaColor = high
                        ? const Color(0xFFE05A47)
                        : (low ? const Color(0xFF5FB878) : muted);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1F1912),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF33291E)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              good.label,
                              style: const TextStyle(
                                color: ink,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${price.toStringAsFixed(1)} g',
                            style: const TextStyle(
                              color: gold,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 56,
                            child: Text(
                              '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(0)}%',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                color: deltaColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  Text(
                    'Active Sieges (${snap.sieges.length})',
                    style: const TextStyle(
                      color: gold,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (snap.sieges.isEmpty)
                    const Text(
                      'No castles currently encircled.',
                      style: TextStyle(color: muted, fontSize: 12),
                    )
                  else
                    ...snap.sieges.map((s) {
                      final prov = state.provinces.firstWhere(
                        (p) => p.id == s.provinceId,
                        orElse: () => state.provinces.first,
                      );
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '${prov.name}: ${s.phase.name.toUpperCase()} (${s.progress}%, garrison ${s.garrisonRemaining})',
                          style: const TextStyle(color: ink, fontSize: 12),
                        ),
                      );
                    }),
                  const SizedBox(height: 10),
                  Text(
                    'Cut-Off Supply Provinces (${snap.cutOffProvinceIds.length})',
                    style: TextStyle(
                      color: snap.cutOffProvinceIds.isEmpty
                          ? const Color(0xFF5FB878)
                          : const Color(0xFFE05A47),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
