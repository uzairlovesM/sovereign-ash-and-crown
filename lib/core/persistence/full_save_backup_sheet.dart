import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/models/game_state.dart';
import 'ai_state_bundle.dart';

/// Combined export/import envelope pairing [GameState] and [AiStateBundle]
/// with a deterministic integrity digest to flag tampered backup strings.
class FullSaveEnvelope {
  const FullSaveEnvelope({
    required this.gameState,
    required this.aiBundle,
    required this.digestHex,
  });

  final GameState gameState;
  final AiStateBundle aiBundle;
  final String digestHex;

  static String computeDigest(String payloadJson) {
    final bytes = utf8.encode('SOVEREIGN_V17::$payloadJson');
    var h1 = 0x811c9dc5;
    var h2 = 0x01000193;
    for (final b in bytes) {
      h1 ^= b;
      h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
      h2 ^= (b + 0x9E) & 0xFF;
      h2 = (h2 * 0x85EBCA6B) & 0xFFFFFFFF;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}${h2.toRadixString(16).padLeft(8, '0')}';
  }

  static String exportFromState(GameState state) {
    final ai = AiStateBundle.captureFromSimulation(state);
    final payload = jsonEncode({
      'game': state.toJson(),
      'ai': ai.toJson(),
    });
    return jsonEncode({
      'format': 'sovereign_full_save_v17',
      'digest': computeDigest(payload),
      'payload': payload,
    });
  }

  static ({FullSaveEnvelope envelope, bool verified}) importFromJson(String raw) {
    final outer = jsonDecode(raw) as Map<String, dynamic>;
    final payload = outer['payload'] as String;
    final storedDigest = (outer['digest'] as String?) ?? '';
    final expectedDigest = computeDigest(payload);
    final verified = storedDigest.isNotEmpty && storedDigest == expectedDigest;

    final inner = jsonDecode(payload) as Map<String, dynamic>;
    final game = GameState.fromJson(inner['game'] as Map<String, dynamic>);
    final ai = AiStateBundle.fromJson(inner['ai'] as Map<String, dynamic>);

    return (
      envelope: FullSaveEnvelope(
        gameState: game,
        aiBundle: ai,
        digestHex: expectedDigest,
      ),
      verified: verified,
    );
  }
}

/// Obsidian & Gold modal sheet allowing players to export, verify, copy,
/// paste, and restore complete `GameState + AiStateBundle` backups.
class FullSaveBackupSheet extends StatefulWidget {
  const FullSaveBackupSheet({
    super.key,
    required this.state,
    required this.onRestore,
  });

  final GameState state;
  final ValueChanged<GameState> onRestore;

  static Future<void> show(
    BuildContext context, {
    required GameState state,
    required ValueChanged<GameState> onRestore,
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
        child: FullSaveBackupSheet(state: state, onRestore: onRestore),
      ),
    );
  }

  @override
  State<FullSaveBackupSheet> createState() => _FullSaveBackupSheetState();
}

class _FullSaveBackupSheetState extends State<FullSaveBackupSheet> {
  static const _gold = Color(0xFFD4AF37);
  static const _ink = Color(0xFFEDE2CC);
  static const _muted = Color(0xFFAA9C82);

  final TextEditingController _input = TextEditingController();
  String _status = 'Export current realm or paste a backup JSON below.';
  Color _statusColor = _muted;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _exportAndCopy() async {
    final json = FullSaveEnvelope.exportFromState(widget.state);
    await Clipboard.setData(ClipboardData(text: json));
    setState(() {
      _input.text = json;
      _status = 'Backup copied to clipboard (${json.length} bytes) · Verified ✓';
      _statusColor = const Color(0xFF5FB878);
    });
  }

  void _importAndRestore() {
    final raw = _input.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _status = 'Paste a save JSON string first.';
        _statusColor = const Color(0xFFE05A47);
      });
      return;
    }
    try {
      final result = FullSaveEnvelope.importFromJson(raw);
      result.envelope.aiBundle.applyToSimulation();
      widget.onRestore(result.envelope.gameState);
      setState(() {
        _status = result.verified
            ? 'Restored Turn ${result.envelope.gameState.turn} · Verified ✓'
            : 'Restored Turn ${result.envelope.gameState.turn} · Signature Modified ⚠';
        _statusColor = result.verified
            ? const Color(0xFF5FB878)
            : const Color(0xFFE0A447);
      });
    } on Object catch (e) {
      setState(() {
        _status = 'Invalid backup format: $e';
        _statusColor = const Color(0xFFE05A47);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  color: _gold.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Row(
              children: [
                Icon(Icons.verified_user_outlined, color: _gold, size: 22),
                SizedBox(width: 8),
                Text(
                  'Full Save Backup (Game + AI)',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(_status, style: TextStyle(color: _statusColor, fontSize: 12)),
            const SizedBox(height: 10),
            Expanded(
              child: TextField(
                controller: _input,
                maxLines: null,
                expands: true,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 11,
                  fontFamily: 'monospace',
                ),
                decoration: InputDecoration(
                  hintText: 'Paste exported Sovereign JSON here...',
                  hintStyle: const TextStyle(color: _muted),
                  filled: true,
                  fillColor: const Color(0xFF1E1912),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF3E3224)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _gold,
                      side: const BorderSide(color: _gold),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _exportAndCopy,
                    icon: const Icon(Icons.copy_outlined, size: 18),
                    label: const Text('Export & Copy'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: const Color(0xFF14110D),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _importAndRestore,
                    icon: const Icon(Icons.restore_outlined, size: 18),
                    label: const Text(
                      'Verify & Restore',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
