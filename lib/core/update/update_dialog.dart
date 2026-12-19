import 'dart:io';

import 'package:flutter/material.dart';

import 'github_auto_updater.dart';

/// Obsidian & Gold on-demand GitHub Release updater dialog.
/// Nothing is checked or downloaded until the user explicitly taps the trigger.
class UpdateDialog extends StatefulWidget {
  const UpdateDialog({
    super.key,
    required this.currentVersion,
    this.owner = GitHubAutoUpdater.defaultOwner,
    this.repo = GitHubAutoUpdater.defaultRepo,
  });

  final String currentVersion;
  final String owner;
  final String repo;

  static Future<void> show(
    BuildContext context, {
    required String currentVersion,
    String owner = GitHubAutoUpdater.defaultOwner,
    String repo = GitHubAutoUpdater.defaultRepo,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => UpdateDialog(
        currentVersion: currentVersion,
        owner: owner,
        repo: repo,
      ),
    );
  }

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  static const _gold = Color(0xFFD4AF37);
  static const _ink = Color(0xFFEDE2CC);
  static const _muted = Color(0xFFAA9C82);

  final TextEditingController _tokenController = TextEditingController();
  bool _checking = false;
  bool _downloading = false;
  bool _showTokenInput = false;
  double _progress = 0.0;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  GitHubReleaseInfo? _release;
  File? _downloadedFile;
  String _status = 'Tap "Check GitHub" to look for a newer release.';
  Color _statusColor = _muted;

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _checkUpdates() async {
    setState(() {
      _checking = true;
      _downloadedFile = null;
      _status = 'Checking latest release on GitHub...';
      _statusColor = _muted;
    });
    try {
      final info = await GitHubAutoUpdater.fetchLatestRelease(
        owner: widget.owner,
        repo: widget.repo,
        authToken: _tokenController.text,
      );
      final newer =
          GitHubAutoUpdater.isNewerVersion(info.tagName, widget.currentVersion);
      if (!mounted) return;
      setState(() {
        _release = info;
        _checking = false;
        if (newer) {
          _status = 'Update available: ${info.tagName} (Current: v${widget.currentVersion})';
          _statusColor = const Color(0xFF5FB878);
        } else {
          _status = 'You are already on the latest version (${info.tagName}).';
          _statusColor = _gold;
        }
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _status = 'Update check failed: $e';
        _statusColor = const Color(0xFFE05A47);
      });
    }
  }

  Future<void> _downloadLatest() async {
    final info = _release;
    if (info == null || !info.hasDownloadableAsset) return;
    setState(() {
      _downloading = true;
      _progress = 0.0;
      _receivedBytes = 0;
      _totalBytes = info.assetSizeBytes;
      _status = 'Downloading ${info.assetName}...';
      _statusColor = _gold;
    });
    try {
      final saved = await GitHubAutoUpdater.downloadReleaseAsset(
        release: info,
        authToken: _tokenController.text,
        onProgress: (ratio, received, total) {
          if (!mounted) return;
          setState(() {
            _progress = ratio;
            _receivedBytes = received;
            _totalBytes = total;
          });
        },
      );
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _downloadedFile = saved;
        _status = 'Downloaded cleanly! Open file to install update.';
        _statusColor = const Color(0xFF5FB878);
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _status = 'Download failed: $e';
        _statusColor = const Color(0xFFE05A47);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _release;
    final hasNewer = info != null &&
        GitHubAutoUpdater.isNewerVersion(info.tagName, widget.currentVersion);

    return AlertDialog(
      backgroundColor: const Color(0xFF1A1510),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: _gold.withValues(alpha: 0.4)),
      ),
      title: const Row(
        children: [
          Icon(Icons.system_update_outlined, color: _gold, size: 22),
          SizedBox(width: 8),
          Text(
            'In-App Update',
            style: TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Installed: v${widget.currentVersion}',
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Text(_status, style: TextStyle(color: _statusColor, fontSize: 13)),
            if (info != null && info.notes.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF110D09),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF33291E)),
                ),
                child: Text(
                  info.notes.trim(),
                  style: const TextStyle(color: _ink, fontSize: 12),
                ),
              ),
            ],
            if (_downloading) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: _totalBytes > 0 ? _progress : null,
                  minHeight: 8,
                  backgroundColor: const Color(0xFF0E0B08),
                  valueColor: const AlwaysStoppedAnimation<Color>(_gold),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${(_progress * 100).round()}% · ${(_receivedBytes / 1024 / 1024).toStringAsFixed(2)} MB',
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
            ],
            if (_downloadedFile != null) ...[
              const SizedBox(height: 10),
              Text(
                'Saved to:\n${_downloadedFile!.path}',
                style: const TextStyle(
                  color: Color(0xFF5FB878),
                  fontSize: 11,
                  fontFamily: 'monospace',
                ),
              ),
            ],
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => setState(() => _showTokenInput = !_showTokenInput),
              child: Text(
                _showTokenInput
                    ? 'Hide Private Repo Token'
                    : 'Private repo? Enter read-only token',
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
            ),
            if (_showTokenInput)
              TextField(
                controller: _tokenController,
                obscureText: true,
                style: const TextStyle(color: _ink, fontSize: 12),
                decoration: InputDecoration(
                  hintText: 'github_pat_... (kept in memory only)',
                  hintStyle: const TextStyle(color: _muted, fontSize: 11),
                  filled: true,
                  fillColor: const Color(0xFF110D09),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: (_downloading) ? null : () => Navigator.of(context).pop(),
          child: const Text('Close', style: TextStyle(color: _muted)),
        ),
        if (!_checking && !_downloading)
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: _gold,
              side: const BorderSide(color: _gold),
            ),
            onPressed: _checkUpdates,
            child: const Text('Check GitHub'),
          ),
        if (hasNewer && info.hasDownloadableAsset && !_downloading)
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _gold,
              foregroundColor: const Color(0xFF14110D),
            ),
            onPressed: _downloadLatest,
            child: Text('Download ${info.tagName}'),
          ),
      ],
    );
  }
}
