/// Single source of truth for Sovereign: Ash & Crown release versioning.
/// Must stay synchronized with `version:` in `pubspec.yaml`.
class AppVersion {
  const AppVersion._();

  static const String name = '17.0.0';
  static const int buildNumber = 17;
  static const String tag = 'v$name';
  static const String display = 'Sovereign: Ash & Crown v$name';
}
