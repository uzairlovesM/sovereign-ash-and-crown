import 'dart:math';

/// Deterministic seeded PRNG wrapper so every world seed reproduces
/// the exact same continent, dynasties, and river/coastline noise.
class SeededRng {
  SeededRng(int seed) : _rng = Random(seed);

  final Random _rng;

  int nextInt(int max) => _rng.nextInt(max);

  int rangeInt(int min, int max) => min + _rng.nextInt(max - min + 1);

  double nextDouble() => _rng.nextDouble();

  double rangeDouble(double min, double max) =>
      min + _rng.nextDouble() * (max - min);

  bool chance(double probability) => _rng.nextDouble() < probability;

  T pick<T>(List<T> items) => items[_rng.nextInt(items.length)];
}
