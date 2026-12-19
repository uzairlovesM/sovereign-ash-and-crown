import 'package:flutter/material.dart';

import '../../domain/engine/relationship_engine.dart';
import '../../domain/engine/simulation_engine.dart';
import '../../domain/models/game_state.dart';
import '../../domain/models/kingdom.dart';

enum _RelFilter { all, allies, neutral, hostile }

/// Obsidian & Gold modal sheet displaying bilateral 0..100 relationship bars,
/// tier badges, recent trend arrows, gameplay multipliers, and full reason
/// history for every rival kingdom.
class RelationshipMatrixSheet extends StatefulWidget {
  const RelationshipMatrixSheet({
    super.key,
    required this.state,
    this.matrix,
  });

  final GameState state;
  final RelationshipMatrix? matrix;

  static Future<void> show(
    BuildContext context,
    GameState state, {
    RelationshipMatrix? matrix,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14110D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.84,
        child: RelationshipMatrixSheet(state: state, matrix: matrix),
      ),
    );
  }

  @override
  State<RelationshipMatrixSheet> createState() =>
      _RelationshipMatrixSheetState();
}

class _RelationshipMatrixSheetState extends State<RelationshipMatrixSheet> {
  static const _bgCard = Color(0xFF1F1912);
  static const _gold = Color(0xFFD4AF37);
  static const _ink = Color(0xFFEDE2CC);
  static const _muted = Color(0xFFAA9C82);

  _RelFilter _filter = _RelFilter.all;
  String? _expandedKingdomId;

  @override
  Widget build(BuildContext context) {
    final matrix = widget.matrix ??
        SimulationEngine.relationsForSeed(
          widget.state.seed,
          state: widget.state,
        );
    final playerId = widget.state.playerKingdomId;

    final rivals = widget.state.kingdoms
        .where((k) => k.id != playerId)
        .map((k) => (
              kingdom: k,
              entry: matrix.entryBetween(k.id, playerId, widget.state.turn),
            ))
        .where((row) {
      final s = row.entry.score;
      return switch (_filter) {
        _RelFilter.all => true,
        _RelFilter.allies => s >= 60,
        _RelFilter.neutral => s >= 45 && s < 60,
        _RelFilter.hostile => s < 45,
      };
    }).toList()
      ..sort((a, b) => b.entry.score.compareTo(a.entry.score));

    return SafeArea(
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: _gold.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                const Icon(Icons.handshake_outlined, color: _gold, size: 22),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Court Relations (0–100)',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Text(
                  '${rivals.length} Realms',
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              children: [
                _buildFilterChip(_RelFilter.all, 'All'),
                _buildFilterChip(_RelFilter.allies, 'Allies (60+)'),
                _buildFilterChip(_RelFilter.neutral, 'Neutral (45–59)'),
                _buildFilterChip(_RelFilter.hostile, 'Hostile (<45)'),
              ],
            ),
          ),
          const Divider(color: Color(0xFF33291E), height: 1),
          Expanded(
            child: rivals.isEmpty
                ? const Center(
                    child: Text(
                      'No kingdoms match this diplomatic band.',
                      style: TextStyle(color: _muted, fontSize: 14),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: rivals.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final item = rivals[index];
                      return _buildKingdomCard(item.kingdom, item.entry);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(_RelFilter value, String label) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: selected,
        label: Text(label),
        selectedColor: _gold.withValues(alpha: 0.24),
        backgroundColor: _bgCard,
        side: BorderSide(
          color: selected ? _gold : const Color(0xFF3B3023),
        ),
        labelStyle: TextStyle(
          color: selected ? _gold : _muted,
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
        onSelected: (_) => setState(() => _filter = value),
      ),
    );
  }

  Widget _buildKingdomCard(Kingdom kingdom, RelationshipEntry entry) {
    final tier = entry.tier;
    final tierColor = Color(tier.colorValue);
    final trend = entry.recentTrend;
    final isExpanded = _expandedKingdomId == kingdom.id;

    final trendIcon = trend > 0
        ? Icons.arrow_drop_up
        : (trend < 0 ? Icons.arrow_drop_down : Icons.remove);
    final trendColor = trend > 0
        ? const Color(0xFF5FB878)
        : (trend < 0 ? const Color(0xFFE05A47) : _muted);
    final trendLabel = trend > 0 ? '+$trend' : '$trend';

    final treatyMod = RelationshipMatrix.treatyAcceptanceModifier(entry.score);
    final tradeMult = RelationshipMatrix.tradeYieldMultiplier(entry.score);
    final warMult = RelationshipMatrix.warAggressionMultiplier(entry.score);

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => setState(() {
        _expandedKingdomId = isExpanded ? null : kingdom.id;
      }),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: tierColor.withValues(alpha: isExpanded ? 0.85 : 0.45),
            width: isExpanded ? 1.4 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Color(kingdom.colorValue),
                    shape: BoxShape.circle,
                    border: Border.all(color: _gold.withValues(alpha: 0.6)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    kingdom.name,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(trendIcon, color: trendColor, size: 18),
                Text(
                  trendLabel,
                  style: TextStyle(
                    color: trendColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: tierColor.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: tierColor.withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    '${entry.score}/100 · ${tier.label}',
                    style: TextStyle(
                      color: tierColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: entry.score / 100.0,
                minHeight: 8,
                backgroundColor: const Color(0xFF0E0B08),
                valueColor: AlwaysStoppedAnimation<Color>(tierColor),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  'Treaty: ${treatyMod >= 0 ? '+$treatyMod' : '$treatyMod'}',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
                Text(
                  'Trade: ${tradeMult.toStringAsFixed(2)}×',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
                Text(
                  'War Risk: ${warMult.toStringAsFixed(2)}×',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
                Text(
                  'Trait: ${kingdom.personality.name}',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
            if (isExpanded) ...[
              const SizedBox(height: 12),
              const Divider(color: Color(0xFF33291E), height: 1),
              const SizedBox(height: 10),
              const Text(
                'Recent Diplomatic History',
                style: TextStyle(
                  color: _gold,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              if (entry.history.isEmpty)
                const Text(
                  'No major incidents recorded yet.',
                  style: TextStyle(color: _muted, fontSize: 12),
                )
              else
                ...entry.history.take(6).map((h) {
                  final pos = h.delta >= 0;
                  final c = pos
                      ? const Color(0xFF5FB878)
                      : const Color(0xFFE05A47);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 44,
                          child: Text(
                            'T${h.turn}',
                            style: const TextStyle(color: _muted, fontSize: 11),
                          ),
                        ),
                        SizedBox(
                          width: 40,
                          child: Text(
                            pos ? '+${h.delta}' : '${h.delta}',
                            style: TextStyle(
                              color: c,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            h.reason,
                            style: const TextStyle(color: _ink, fontSize: 12),
                          ),
                        ),
                        Text(
                          '→ ${h.resultingScore}',
                          style: const TextStyle(color: _muted, fontSize: 11),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ],
        ),
      ),
    );
  }
}
