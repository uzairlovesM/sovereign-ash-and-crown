import 'package:flutter/material.dart';

import '../../core/persistence/full_save_backup_sheet.dart';
import '../../core/update/update_dialog.dart';
import '../../domain/models/game_state.dart';
import '../../domain/models/province.dart';
import '../battle/tactical_battle_canvas.dart';
import '../diplomacy/relationship_matrix_sheet.dart';
import '../map/atlas_3d_viewer_screen.dart';

/// Unified Obsidian & Gold quick-access launcher connecting all v16/v17
/// grand-strategy screens without altering legacy navigation tabs.
class SovereignCommandHub extends StatelessWidget {
  const SovereignCommandHub({
    super.key,
    required this.state,
    required this.onRestoreSave,
    this.currentVersion = '17.0.0',
  });

  final GameState state;
  final ValueChanged<GameState> onRestoreSave;
  final String currentVersion;

  static Future<void> show(
    BuildContext context, {
    required GameState state,
    required ValueChanged<GameState> onRestoreSave,
    String currentVersion = '17.0.0',
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14110D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SovereignCommandHub(
        state: state,
        onRestoreSave: onRestoreSave,
        currentVersion: currentVersion,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD4AF37);
    const ink = Color(0xFFEDE2CC);
    const muted = Color(0xFFAA9C82);

    final activeWar = state.wars.isNotEmpty ? state.wars.first : null;
    final warProv = activeWar == null
        ? null
        : state.provinces.firstWhere(
            (p) => p.id == activeWar.targetProvinceId,
            orElse: () => state.provinces.first,
          );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: gold.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),
            const Row(
              children: [
                Icon(Icons.auto_awesome_outlined, color: gold, size: 20),
                SizedBox(width: 8),
                Text(
                  'Sovereign Command Hub (v17)',
                  style: TextStyle(
                    color: ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Launch 2.5D atlas, 0–100 relations, tactical battle, backups, or updates.',
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ),
            const SizedBox(height: 14),
            _HubTile(
              icon: Icons.view_in_ar_rounded,
              title: '2.5D Grand Atlas',
              subtitle: 'Zoom-LOD castles, trade caravans, siege smoke & supply check',
              onTap: () {
                Navigator.of(context).pop();
                Atlas3DViewerScreen.open(context, state);
              },
            ),
            _HubTile(
              icon: Icons.handshake_outlined,
              title: 'Court Relations (0–100)',
              subtitle: 'Live scores, trend arrows, multipliers & diplomatic history',
              onTap: () {
                Navigator.of(context).pop();
                RelationshipMatrixSheet.show(context, state);
              },
            ),
            _HubTile(
              icon: Icons.shield_outlined,
              title: 'Tactical Battle Arena',
              subtitle: warProv != null
                  ? 'Live clash ready at ${warProv.name}'
                  : 'Run a 2.5D formation skirmish drill',
              onTap: () {
                Navigator.of(context).pop();
                TacticalBattleCanvas.show(
                  context,
                  battleTitle: warProv != null
                      ? 'Battle of ${warProv.name}'
                      : 'Royal Training Skirmish',
                  biome: warProv?.biome ?? Biome.plains,
                  playerTroops: state.playerKingdom.manpower.clamp(300, 3000),
                  enemyTroops: 850,
                );
              },
            ),
            _HubTile(
              icon: Icons.verified_user_outlined,
              title: 'Full Save Backup (Game + AI)',
              subtitle: 'Export/import verified JSON including grudges & 0–100 relations',
              onTap: () {
                Navigator.of(context).pop();
                FullSaveBackupSheet.show(
                  context,
                  state: state,
                  onRestore: onRestoreSave,
                );
              },
            ),
            _HubTile(
              icon: Icons.system_update_outlined,
              title: 'Check GitHub Updates',
              subtitle: 'On-demand download from latest release (v$currentVersion)',
              onTap: () {
                Navigator.of(context).pop();
                UpdateDialog.show(context, currentVersion: currentVersion);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HubTile extends StatelessWidget {
  const _HubTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: const Color(0xFF1F1912),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Icon(icon, color: const Color(0xFFD4AF37), size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Color(0xFFEDE2CC),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Color(0xFFAA9C82),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFFAA9C82),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
