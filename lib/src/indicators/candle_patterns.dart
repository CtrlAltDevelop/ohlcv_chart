import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' show Color;

import '../chart_style.dart';
import '../entity/k_line_entity.dart';
import 'indicator.dart';

/// A candlestick pattern [detectCandlePatterns] recognises.
enum CandlePattern {
  /// Opened and closed at nearly the same price.
  doji('Doji', isBullish: null),

  /// A long lower wick after a fall.
  hammer('Hammer', isBullish: true),

  /// A long upper wick after a rise.
  shootingStar('Shooting', isBullish: false),

  /// A rising body covering the falling one before it.
  bullishEngulfing('Engulf+', isBullish: true),

  /// A falling body covering the rising one before it.
  bearishEngulfing('Engulf-', isBullish: false),

  /// A long fall, a pause, then a recovery past its middle.
  morningStar('MStar', isBullish: true),

  /// A long rise, a pause, then a fall past its middle.
  eveningStar('EStar', isBullish: false);

  const CandlePattern(this.label, {required this.isBullish});

  /// The short text drawn beside the marker.
  final String label;

  /// The direction the pattern suggests, or null for neither.
  final bool? isBullish;
}

double _body(KLineEntity c) => (c.close - c.open).abs();

/// The pattern ending on candle [i], the longest one first.
CandlePattern? _patternAt(List<KLineEntity> candles, int i) {
  final c = candles[i];
  final range = c.high - c.low;
  if (range <= 0) return null;
  final body = _body(c);

  if (i >= 2) {
    final first = candles[i - 2];
    final middle = candles[i - 1];
    final long = _body(first) >= (first.high - first.low) * 0.5;
    if (long && _body(middle) <= _body(first) * 0.3) {
      final half = (first.open + first.close) / 2;
      if (first.close < first.open && c.close > c.open && c.close > half) {
        return CandlePattern.morningStar;
      }
      if (first.close > first.open && c.close < c.open && c.close < half) {
        return CandlePattern.eveningStar;
      }
    }
  }

  if (i >= 1) {
    final before = candles[i - 1];
    if (body > _body(before) && _body(before) > 0) {
      if (before.close < before.open &&
          c.close > c.open &&
          c.open <= before.close &&
          c.close >= before.open) {
        return CandlePattern.bullishEngulfing;
      }
      if (before.close > before.open &&
          c.close < c.open &&
          c.open >= before.close &&
          c.close <= before.open) {
        return CandlePattern.bearishEngulfing;
      }
    }
  }

  if (body <= range * 0.1) return CandlePattern.doji;

  if (i >= 3) {
    final drift = candles[i - 1].close - candles[i - 3].close;
    final upper = c.high - math.max(c.open, c.close);
    final lower = math.min(c.open, c.close) - c.low;
    if (drift < 0 && lower >= body * 2 && upper <= body) {
      return CandlePattern.hammer;
    }
    if (drift > 0 && upper >= body * 2 && lower <= body) {
      return CandlePattern.shootingStar;
    }
  }
  return null;
}

/// Finds candlestick patterns, at most one per candle, oldest first.
///
/// `index` is the candle that completes the pattern.
List<({int index, CandlePattern pattern})> detectCandlePatterns(
  List<KLineEntity> candles,
) => [
  for (var i = 0; i < candles.length; i++)
    if (_patternAt(candles, i) case final pattern?)
      (index: i, pattern: pattern),
];

/// Marks candlestick patterns over the candles: bullish ones at the low,
/// the rest at the high.
class CandlePatternIndicator extends Indicator {
  /// Creates a pattern marker layer.
  CandlePatternIndicator({Color? color})
    : super(colors: color == null ? null : [color]);

  /// Label per candle index, filled in by [compute].
  Map<int, String> _labels = const {};

  @override
  IndicatorPlacement get placement => IndicatorPlacement.overlay;

  @override
  String get name => 'CDL';

  @override
  String get label => 'Patterns';

  @override
  List<IndicatorLine> get lines => const [
    IndicatorLine('Pattern', shape: IndicatorShape.markers),
  ];

  @override
  List<Object?> get settings => const [];

  @override
  IndicatorFormat get format => IndicatorFormat.price;

  @override
  IndicatorSeries compute(List<KLineEntity> candles) {
    final found = detectCandlePatterns(candles);
    _labels = {for (final hit in found) hit.index: hit.pattern.label};
    final values = List<double?>.filled(candles.length, null);
    for (final hit in found) {
      final c = candles[hit.index];
      values[hit.index] = hit.pattern.isBullish == true ? c.low : c.high;
    }
    return IndicatorSeries([values]);
  }

  @override
  String? markerLabel(int line, int index) => _labels[index];

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      theme.waveColor;
}
