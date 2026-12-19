import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Metadata describing the latest GitHub Release for on-demand in-app updates.
class GitHubReleaseInfo {
  const GitHubReleaseInfo({
    required this.tagName,
    required this.name,
    required this.notes,
    required this.publishedAt,
    required this.downloadUrl,
    required this.assetName,
    required this.assetSizeBytes,
  });

  final String tagName;
  final String name;
  final String notes;
  final String publishedAt;
  final String? downloadUrl;
  final String? assetName;
  final int assetSizeBytes;

  bool get hasDownloadableAsset =>
      downloadUrl != null && downloadUrl!.isNotEmpty && assetName != null;

  static GitHubReleaseInfo fromJson(Map<String, dynamic> json) {
    final assets = (json['assets'] as List<dynamic>?) ?? const [];
    Map<String, dynamic>? chosen;

    // Prefer direct .apk first, then .apks/.zip bundle fallback.
    for (final raw in assets) {
      final a = raw as Map<String, dynamic>;
      final n = ((a['name'] as String?) ?? '').toLowerCase();
      if (n.endsWith('.apk')) {
        chosen = a;
        break;
      }
    }
    chosen ??= assets.cast<Map<String, dynamic>>().firstWhere(
          (a) {
            final n = ((a['name'] as String?) ?? '').toLowerCase();
            return n.endsWith('.apks') || n.endsWith('.zip');
          },
          orElse: () => <String, dynamic>{},
        );

    final url = chosen['browser_download_url'] as String?;
    final asset = chosen['name'] as String?;
    final size = (chosen['size'] as num?)?.toInt() ?? 0;

    return GitHubReleaseInfo(
      tagName: (json['tag_name'] as String?) ?? 'v0.0.0',
      name: (json['name'] as String?) ?? 'Release',
      notes: (json['body'] as String?) ?? '',
      publishedAt: (json['published_at'] as String?) ?? '',
      downloadUrl: url,
      assetName: asset,
      assetSizeBytes: size,
    );
  }
}

/// Zero-dependency, Play-Protect-safe GitHub Release updater.
/// Checks and downloads ONLY when explicitly triggered by the user.
class GitHubAutoUpdater {
  const GitHubAutoUpdater._();

  static const String defaultOwner = 'uzairlovesM';
  static const String defaultRepo = 'sovereign-ash-and-crown';

  /// Parses semantic versions like `v17.2.1` or `17.2.1+42` into `[17, 2, 1]`.
  static List<int> parseVersion(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first;
    final parts = cleaned.split('.');
    return [
      for (var i = 0; i < 3; i++)
        i < parts.length ? (int.tryParse(parts[i]) ?? 0) : 0,
    ];
  }

  /// Returns `true` strictly when [remoteTag] is newer than [currentVersion].
  static bool isNewerVersion(String remoteTag, String currentVersion) {
    final r = parseVersion(remoteTag);
    final c = parseVersion(currentVersion);
    for (var i = 0; i < 3; i++) {
      if (r[i] > c[i]) return true;
      if (r[i] < c[i]) return false;
    }
    return false;
  }

  /// Queries GitHub Releases API for the latest published release.
  /// Pass an optional read-only [authToken] ONLY at runtime if the repo is private.
  static Future<GitHubReleaseInfo> fetchLatestRelease({
    String owner = defaultOwner,
    String repo = defaultRepo,
    String? authToken,
  }) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final uri =
          Uri.parse('https://api.github.com/repos/$owner/$repo/releases/latest');
      final req = await client.getUrl(uri);
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      req.headers.set(HttpHeaders.userAgentHeader, 'Sovereign-AshAndCrown-Updater');
      if (authToken != null && authToken.trim().isNotEmpty) {
        req.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer ${authToken.trim()}',
        );
      }

      final res = await req.close();
      final body = await utf8.decoder.bind(res).join();

      if (res.statusCode == 404) {
        throw const HttpException(
          'No published release found yet (or repository is private without a read-only token).',
        );
      }
      if (res.statusCode != 200) {
        throw HttpException('GitHub API returned HTTP ${res.statusCode}.');
      }

      final json = jsonDecode(body) as Map<String, dynamic>;
      return GitHubReleaseInfo.fromJson(json);
    } finally {
      client.close(force: true);
    }
  }

  /// Downloads [release]'s attached APK/ZIP atomically into app-scoped storage:
  /// `Android/data/com.sovereign.ashandcrown/files/updates/<assetName>`.
  static Future<File> downloadReleaseAsset({
    required GitHubReleaseInfo release,
    required void Function(double progress, int received, int total) onProgress,
    String? authToken,
  }) async {
    final url = release.downloadUrl;
    final assetName = release.assetName;
    if (url == null || assetName == null) {
      throw const FormatException('Selected release has no downloadable APK/ZIP asset.');
    }

    final baseDir = await getExternalStorageDirectory() ??
        await getApplicationDocumentsDirectory();
    final updatesDir = Directory('${baseDir.path}/updates');
    if (!updatesDir.existsSync()) {
      updatesDir.createSync(recursive: true);
    }

    final targetFile = File('${updatesDir.path}/$assetName');
    final tempFile = File('${targetFile.path}.tmp');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 25);

    try {
      final req = await client.getUrl(Uri.parse(url));
      req.headers.set(HttpHeaders.userAgentHeader, 'Sovereign-AshAndCrown-Updater');
      if (authToken != null && authToken.trim().isNotEmpty) {
        req.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer ${authToken.trim()}',
        );
      }

      final res = await req.close();
      if (res.statusCode != 200) {
        throw HttpException('Download failed with HTTP ${res.statusCode}.');
      }

      final total = res.contentLength > 0 ? res.contentLength : release.assetSizeBytes;
      var received = 0;
      final sink = tempFile.openWrite();

      await for (final chunk in res) {
        sink.add(chunk);
        received += chunk.length;
        final ratio = total > 0 ? (received / total).clamp(0.0, 1.0) : 0.0;
        onProgress(ratio, received, total);
      }
      await sink.flush();
      await sink.close();

      if (received < 1024) {
        if (tempFile.existsSync()) tempFile.deleteSync();
        throw const FormatException('Downloaded file is unexpectedly small or empty.');
      }

      if (targetFile.existsSync()) targetFile.deleteSync();
      return tempFile.renameSync(targetFile.path);
    } catch (_) {
      if (tempFile.existsSync()) tempFile.deleteSync();
      rethrow;
    } finally {
      client.close(force: true);
    }
  }
}
