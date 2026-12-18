# Sovereign: Ash & Crown

Zero-asset procedural medieval grand strategy game built with Flutter, Riverpod, SQLite (`sqflite`), CustomPainter Voronoi-style continent rendering, and a GLSL volumetric shader intro.

## Key Features
- **Procedural Continent Map:** Deterministic seeded map with jittered provinces, noisy borders, dual adjacency graph, biomes, and cached `PictureRecorder` rendering.
- **Transparent Diplomacy (Treaty Score):** Live score preview explaining every positive/negative modifier before signing alliances, defensive pacts, truces, trade deals, or annual tribute.
- **Interactive Battle Cards:** Active tactical decisions during wars instead of passive auto-resolve.
- **Clear Unrest Breakdown:** Know exactly why provinces or vassals are angry, with gold and non-gold remedies.
- **Dynasty & Legacy:** 5 inherited sovereign attributes (*Economy, War, Intrigue, Learning, Diplomacy*), chained storylines, and a Hall of Sovereigns.
- **Offline-First & Zero-Budget:** Local SQLite persistence, zero paid APIs, zero high-risk Android permissions.

## Build & Run
```bash
flutter pub get
flutter analyze --fatal-infos
flutter test
flutter run
```
