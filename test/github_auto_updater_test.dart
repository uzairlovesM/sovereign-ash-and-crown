import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_ash_and_crown/core/update/github_auto_updater.dart';

void main() {
  test('Semantic version comparison detects newer GitHub tags accurately', () {
    expect(GitHubAutoUpdater.isNewerVersion('v17.1.0', '17.0.0'), isTrue);
    expect(GitHubAutoUpdater.isNewerVersion('18.0.0', '17.9.9'), isTrue);
    expect(GitHubAutoUpdater.isNewerVersion('v17.0.0', '17.0.0'), isFalse);
    expect(GitHubAutoUpdater.isNewerVersion('v16.9.0', '17.0.0'), isFalse);
    expect(GitHubAutoUpdater.isNewerVersion('v17.0.1+5', '17.0.0'), isTrue);
  });

  test('GitHubReleaseInfo prefers direct APK asset over ZIP bundle', () {
    final info = GitHubReleaseInfo.fromJson({
      'tag_name': 'v17.2.0',
      'name': 'Crown Update',
      'body': 'Smarter AI and 2.5D castles.',
      'published_at': '2026-12-19T00:00:00Z',
      'assets': [
        {
          'name': 'sovereign-ash-and-crown-release.zip',
          'browser_download_url': 'https://example.com/app.zip',
          'size': 20000000,
        },
        {
          'name': 'sovereign-ash-and-crown.apk',
          'browser_download_url': 'https://example.com/app.apk',
          'size': 15000000,
        },
      ],
    });
    expect(info.hasDownloadableAsset, isTrue);
    expect(info.assetName, 'sovereign-ash-and-crown.apk');
    expect(info.assetSizeBytes, 15000000);
  });
}
