import 'dart:convert';

/// Park–Miller with multiplier 48271. All intermediate values fit in 53 bits.
final class SeededRandom {
  SeededRandom(int seed) : _state = (seed - 1) % _population + 1;

  static const _modulus = 2147483647;
  static const _population = _modulus - 1;
  int _state;

  int next() => _state = _state * 48271 % _modulus;

  int below(int bound) {
    RangeError.checkValueInInterval(bound, 1, _population);
    final cutoff = _population - _population % bound;
    int value;
    do {
      value = next() - 1;
    } while (value >= cutoff);
    return value % bound;
  }

  void shuffle<T>(List<T> values) {
    for (var i = values.length - 1; i > 0; i--) {
      final j = below(i + 1);
      final value = values[i];
      values[i] = values[j];
      values[j] = value;
    }
  }

  /// Polynomial hash over canonical UTF-8, followed by one generator step.
  static SeededRandom derive(String query) {
    var hash = 0;
    for (final byte in utf8.encode(query)) {
      hash = (hash * 131 + byte) % _population;
    }
    return SeededRandom(hash + 1)..next();
  }
}
