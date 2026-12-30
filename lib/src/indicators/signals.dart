import '../entity/k_line_entity.dart';

/// Where one line crossed another, as found by [findCrossovers].
class Crossover {
  /// Creates a crossover at [index].
  const Crossover(this.index, {required this.rising});

  /// The first candle on the new side.
  final int index;

  /// True when the first line crossed from below to above the second.
  final bool rising;

  @override
  bool operator ==(Object other) =>
      other is Crossover && other.index == index && other.rising == rising;

  @override
  int get hashCode => Object.hash(index, rising);

  @override
  String toString() => 'Crossover($index, ${rising ? 'up' : 'down'})';
}

/// Every candle where [first] crossed [second], such as a fast average over a
/// slow one, or MACD over its signal line.
///
/// Both are one value per candle, as the indicator series functions return.
/// Touching without crossing is not reported, and a gap (null) forgets which
/// side the line was on. To cross a fixed level, pass a list filled with it.
List<Crossover> findCrossovers(List<double?> first, List<double?> second) {
  final out = <Crossover>[];
  final length = first.length < second.length ? first.length : second.length;
  var side = 0.0;
  for (var i = 0; i < length; i++) {
    final a = first[i];
    final b = second[i];
    if (a == null || b == null || !a.isFinite || !b.isFinite) {
      side = 0;
      continue;
    }
    // Not compareTo, which puts -0.0 below 0.0.
    final now = (a - b).sign;
    if (now == 0) continue;
    if (side != 0 && now != side) out.add(Crossover(i, rising: now > 0));
    side = now;
  }
  return out;
}

/// Price and an oscillator disagreeing between two swings.
class Divergence {
  /// Creates a divergence between the swings at [from] and [to].
  const Divergence(this.from, this.to, {required this.bullish});

  /// Candle index of the earlier swing.
  final int from;

  /// Candle index of the later swing.
  final int to;

  /// True for a lower low in price with a higher low in the oscillator; false
  /// for a higher high in price with a lower high in the oscillator.
  final bool bullish;

  @override
  bool operator ==(Object other) =>
      other is Divergence &&
      other.from == from &&
      other.to == to &&
      other.bullish == bullish;

  @override
  int get hashCode => Object.hash(from, to, bullish);

  @override
  String toString() =>
      'Divergence($from-$to, ${bullish ? 'bullish' : 'bearish'})';
}

/// Regular divergences between [candles] and [oscillator] (an RSI or MACD
/// series, one value per candle), ordered by their later swing.
///
/// A swing is a low (or high) beyond the [strength] candles on each side of it,
/// so the newest [strength] candles cannot be one yet. Only neighbouring swings
/// are compared.
List<Divergence> findDivergences(
  List<KLineEntity> candles,
  List<double?> oscillator, {
  int strength = 3,
}) {
  if (strength < 1) return const [];
  final length = candles.length < oscillator.length
      ? candles.length
      : oscillator.length;

  List<Divergence> scan({required bool bullish}) {
    // Negated highs make a high swing a low swing, so one test covers both.
    double price(int i) => bullish ? candles[i].low : -candles[i].high;
    final out = <Divergence>[];
    int? previous;
    for (var i = strength; i < length - strength; i++) {
      var swing = true;
      for (var k = 1; k <= strength && swing; k++) {
        swing = price(i) < price(i - k) && price(i) <= price(i + k);
      }
      if (!swing) continue;
      final was = previous;
      previous = i;
      if (was == null) continue;
      final before = oscillator[was];
      final now = oscillator[i];
      if (before == null || now == null) continue;
      final disagrees = bullish ? now > before : now < before;
      if (price(i) < price(was) && disagrees) {
        out.add(Divergence(was, i, bullish: bullish));
      }
    }
    return out;
  }

  return [...scan(bullish: true), ...scan(bullish: false)]
    ..sort((a, b) => a.to.compareTo(b.to));
}
