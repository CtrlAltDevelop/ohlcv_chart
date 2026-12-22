import '../entity/fib_retracement.dart';
import '../entity/horizontal_line.dart';
import '../entity/k_line_entity.dart';
import '../entity/trend_line.dart';

/// The index range [from]..[to] clamped to [candles], or null if under two wide.
({int from, int to})? _span(List<KLineEntity> candles, int from, int to) {
  if (candles.isEmpty) return null;
  final start = from.clamp(0, candles.length - 1);
  final end = to.clamp(0, candles.length - 1);
  return end > start ? (from: start, to: end) : null;
}

/// A trend line least-squares fitted through the closes from [from] to [to].
///
/// Indices are clamped to the candles. Returns null where fewer than two
/// candles remain or a candle has no time.
TrendLine? autoTrendLine(List<KLineEntity> candles, {int from = 0, int? to}) {
  final span = _span(candles, from, to ?? candles.length - 1);
  if (span == null) return null;
  final start = candles[span.from].dateTime;
  final end = candles[span.to].dateTime;
  if (start == null || end == null) return null;

  final count = span.to - span.from + 1;
  var sumX = 0.0;
  var sumY = 0.0;
  var sumXY = 0.0;
  var sumXX = 0.0;
  for (var i = 0; i < count; i++) {
    final y = candles[span.from + i].close;
    sumX += i;
    sumY += y;
    sumXY += i * y;
    sumXX += i * i;
  }
  final slope = (count * sumXY - sumX * sumY) / (count * sumXX - sumX * sumX);
  final intercept = (sumY - slope * sumX) / count;
  return TrendLine(
    time1: start,
    price1: intercept,
    time2: end,
    price2: intercept + slope * (count - 1),
  );
}

/// A Fibonacci retracement between the lowest low and highest high in range.
///
/// The 0 level lands on whichever extreme came first, so a rising swing reads
/// from its low to its high and a falling one the other way round. Indices are
/// clamped to the candles; null where fewer than two remain.
FibRetracement? autoFibRetracement(
  List<KLineEntity> candles, {
  int from = 0,
  int? to,
}) {
  final span = _span(candles, from, to ?? candles.length - 1);
  if (span == null) return null;
  var lowAt = span.from;
  var highAt = span.from;
  for (var i = span.from; i <= span.to; i++) {
    if (candles[i].low < candles[lowAt].low) lowAt = i;
    if (candles[i].high > candles[highAt].high) highAt = i;
  }
  final lowTime = candles[lowAt].dateTime;
  final highTime = candles[highAt].dateTime;
  if (lowTime == null || highTime == null || lowAt == highAt) return null;

  final risingSwing = lowAt < highAt;
  return FibRetracement(
    time1: risingSwing ? lowTime : highTime,
    price1: risingSwing ? candles[lowAt].low : candles[highAt].high,
    time2: risingSwing ? highTime : lowTime,
    price2: risingSwing ? candles[highAt].high : candles[lowAt].low,
  );
}

/// Support and resistance levels found from the swing highs and lows.
///
/// A swing is a candle whose high (or low) is the extreme of the [window]
/// candles either side. Swings within [tolerance] (a fraction of price) of each
/// other make one level at their average; those with at least [minTouches] are
/// returned, the most touched [maxLevels] of them, lowest first. Each is titled
/// `Support` or `Resistance` by which side of the last close it sits on.
List<HorizontalLine> autoSupportResistance(
  List<KLineEntity> candles, {
  int from = 0,
  int? to,
  int window = 5,
  double tolerance = 0.01,
  int minTouches = 2,
  int maxLevels = 4,
}) {
  final span = _span(candles, from, to ?? candles.length - 1);
  if (span == null || window < 1) return const [];

  final swings = <double>[];
  for (var i = span.from + window; i <= span.to - window; i++) {
    var isHigh = true;
    var isLow = true;
    for (var k = i - window; k <= i + window; k++) {
      if (k == i) continue;
      // Ties go to the first, so a flat top counts once.
      final high = candles[k].high;
      final low = candles[k].low;
      if (k < i ? high >= candles[i].high : high > candles[i].high) {
        isHigh = false;
      }
      if (k < i ? low <= candles[i].low : low < candles[i].low) isLow = false;
    }
    if (isHigh) swings.add(candles[i].high);
    if (isLow) swings.add(candles[i].low);
  }
  swings.sort();

  final levels = <({double price, int touches})>[];
  var start = 0;
  for (var i = 1; i <= swings.length; i++) {
    if (i < swings.length &&
        swings[i] - swings[start] <= tolerance * swings[start].abs()) {
      continue;
    }
    final touches = i - start;
    if (touches >= minTouches) {
      final sum = swings.sublist(start, i).fold(0.0, (a, b) => a + b);
      levels.add((price: sum / touches, touches: touches));
    }
    start = i;
  }
  levels.sort((a, b) => b.touches.compareTo(a.touches));

  final close = candles[span.to].close;
  final kept = levels.take(maxLevels).map((level) => level.price).toList()
    ..sort();
  return [
    for (final price in kept)
      HorizontalLine(
        price: price,
        title: price <= close ? 'Support' : 'Resistance',
        showLabel: true,
      ),
  ];
}
