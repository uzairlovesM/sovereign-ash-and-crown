# Sovereign: Ash & Crown — v17.0.0

Major grand-strategy release (`version: 17.0.0+17`) upgrading AI intelligence, diplomacy, 2.5D/3D visuals, hybrid world simulation, verified saves, and on-demand in-app updates.

## Highlights
- **36-Question Supreme AI Brain (`AiSupremeBrain`)**: Grudge memory with turn decay, aggressive expansion tracking, anti-hegemon coalitions, famine & winter grain guards, bankruptcy protection, 2-front war refusal, biome/fort target scoring, espionage & counter-espionage, and atmospheric Court Whispers.
- **0–100 Bilateral Relationship Matrix (`RelationshipMatrix` + `RelationshipMatrixSheet`)**: Directed player↔AI and AI↔AI scores (Sworn Enemy → Blood-Bound), trend arrows, personality & ruler diplomacy scaling, seasonal passive drift, and full event history.
- **3-Tier Zoom-LOD 2.5D Grand Atlas (`Atlas3DLodPainter` + `Atlas3DViewerScreen`)**: Far kingdom silhouettes, animated trade caravans, extruded 2.5D castles scaled by fort level, siege smoke plumes, seasonal particles, 3D tilt toggle, and `High 3D` / `Balanced` / `Battery Saver` quality presets.
- **Interactive 2.5D Tactical Battle Arena (`TacticalBattleCanvas`)**: Live squad orders (`Infantry`, `Cavalry`, `Archers`, `Siege`), `Hold`/`Advance`/`Flank`/`Volley`, terrain defense multipliers, morale bars, and animated volley arcs.
- **8 Heavy Hybrid World Engines (`HybridWorldTickEngine`)**: Vassal feudalism, dynamic market & inflation (`Gold`, `Grain`, `Iron`, `Timber`, `Silk`), multi-phase sieges, dynasty bloodline genetics, culture/faith assimilation, AI personality evolution, BFS supply line logistics, and campaign timelapse snapshots.
- **Timelapse Replay & Market Sheets**: Animated Play/Pause + timeline scrubber replay player (`TimelapseReplayScreen`) and live commodity/inflation/siege dashboard (`MarketEconomySheet`).
- **Verified Save Backup (`AiStateBundle` + `FullSaveBackupSheet`)**: Export/import complete `GameState + AI memory + 0–100 relations` JSON with integrity digest verification (`Verified ✓` / `Signature Modified ⚠`).
- **On-Demand GitHub In-App Updater (`GitHubAutoUpdater` + `UpdateDialog`)**: Checks and downloads the latest release asset strictly when triggered by the user, saving cleanly to app-scoped storage.
- **Unified Command Hub (`SovereignCommandHub`)**: One-tap Obsidian & Gold launcher connecting the 2.5D Atlas, 0–100 Relations, Tactical Battle Arena, Save Backup, and Updater.
- **Release Versioning**: Real version synced to `17.0.0+17` in `pubspec.yaml` and `lib/core/config/app_version.dart`.

## Verification
- Automated unit & widget tests passing across AI invariants, 0–100 relationships, save serialization, hybrid world tick, updater semver/asset selection, and Command Hub smoke tests.
- Play Protect 4-permission ban: **PASS**
- Secret pattern scan: **PASS**
