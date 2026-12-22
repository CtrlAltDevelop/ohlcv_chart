import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' show Color;

import '../chart_style.dart';
import '../entity/k_line_entity.dart';
import 'indicator.dart';
import 'series_math.dart' show smaSeries, trueRange;

/// Squeeze Momentum: the momentum histogram, and whether the Bollinger bands
/// (two deviations) sit inside the Keltner channel (1.5 average true ranges).
///
/// `momentum` is the end of a linear regression over [period] candles of the
/// close against the middle of the range and the average, so it starts at index
/// `2 * period - 2`.
({List<double?> momentum, List<bool> squeeze}) squeezeSeries(
  List<KLineEntity> candles,
  int period,
) {
  final count = candles.length;
  final momentum = List<double?>.filled(count, null);
  final squeeze = List<bool>.filled(count, false);
  if (period < 2) return (momentum: momentum, squeeze: squeeze);

  final average = smaSeries(candles, period);
  final delta = List<double?>.filled(count, null);
  for (var i = period - 1; i < count; i++) {
    final mean = average[i];
    if (mean == null) continue;
    var high = candles[i].high;
    var low = candles[i].low;
    var variance = 0.0;
    var range = 0.0;
    for (var k = i - period + 1; k <= i; k++) {
      final c = candles[k];
      high = math.max(high, c.high);
      low = math.min(low, c.low);
      variance += (c.close - mean) * (c.close - mean);
      range += k == 0 ? c.high - c.low : trueRange(c, candles[k - 1]);
    }
    squeeze[i] = 2 * math.sqrt(variance / period) < 1.5 * range / period;
    delta[i] = candles[i].close - ((high + low) / 2 + mean) / 2;
  }

  final meanX = (period - 1) / 2;
  for (var i = 2 * period - 2; i < count; i++) {
    final window = delta.sublist(i - period + 1, i + 1);
    if (window.contains(null)) continue;
    final meanY = window.fold(0.0, (sum, v) => sum + v!) / period;
    var above = 0.0;
    var below = 0.0;
    for (var x = 0; x < period; x++) {
      above += (x - meanX) * (window[x]! - meanY);
      below += (x - meanX) * (x - meanX);
    }
    momentum[i] = meanY + above / below * meanX;
  }
  return (momentum: momentum, squeeze: squeeze);
}

/// Squeeze Momentum, in its own pane: a histogram, with a dot on zero while the
/// squeeze is on.
class SqueezeMomentumIndicator extends Indicator {
  /// Creates a Squeeze Momentum over [period] candles.
  SqueezeMomentumIndicator({this.period = 20, super.colors});

  /// How many candles the bands, the channel and the regression cover.
  final int period;

  @override
  IndicatorPlacement get placement => IndicatorPlacement.pane;

  @override
  String get name => 'SQZ';

  @override
  String get label => 'SQZ($period)';

  @override
  List<IndicatorLine> get lines => const [
    IndicatorLine('MOM', shape: IndicatorShape.histogram),
    IndicatorLine('Squeeze', shape: IndicatorShape.dots),
  ];

  @override
  List<Object?> get settings => [period];

  @override
  bool get includeZero => true;

  @override
  IndicatorSeries compute(List<KLineEntity> candles) {
    final result = squeezeSeries(candles, period);
    return IndicatorSeries([
      result.momentum,
      [for (final on in result.squeeze) on ? 0.0 : null],
    ]);
  }

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      line == 0 ? theme.macdColor : theme.kColor;

  @override
  Color? colorForPoint(
    int line,
    int index,
    KLineEntity candle,
    double value,
    ChartColors theme,
  ) {
    if (line != 0 || colors != null) return null;
    return value >= 0 ? theme.upColor : theme.dnColor;
  }
}

/// Kaufman's adaptive moving average: follows closely while the [period]
/// window trends, and barely moves while it chops.
///
/// [fast] and [slow] are the EMA lengths it adapts between.
List<double?> kamaSeries(
  List<KLineEntity> candles,
  int period, {
  int fast = 2,
  int slow = 30,
}) {
  final out = List<double?>.filled(candles.length, null);
  if (period < 1 || candles.length <= period) return out;
  final fastest = 2 / (fast + 1);
  final slowest = 2 / (slow + 1);
  var average = candles[period - 1].close;
  for (var i = period; i < candles.length; i++) {
    var path = 0.0;
    for (var k = i - period + 1; k <= i; k++) {
      path += (candles[k].close - candles[k - 1].close).abs();
    }
    final move = (candles[i].close - candles[i - period].close).abs();
    final efficiency = path == 0 ? 0.0 : move / path;
    final weight = math.pow(efficiency * (fastest - slowest) + slowest, 2);
    average += weight * (candles[i].close - average);
    out[i] = average;
  }
  return out;
}

/// Kaufman's adaptive moving average, drawn over the candles.
class KamaIndicator extends Indicator {
  /// Creates a KAMA measuring efficiency over [period] candles.
  KamaIndicator({this.period = 10, Color? color})
    : super(colors: color == null ? null : [color]);

  /// How many candles the efficiency ratio covers.
  final int period;

  @override
  IndicatorPlacement get placement => IndicatorPlacement.overlay;

  @override
  String get name => 'KAMA';

  @override
  String get label => 'KAMA($period)';

  @override
  List<IndicatorLine> get lines => const [IndicatorLine('KAMA')];

  @override
  List<Object?> get settings => [period];

  @override
  IndicatorFormat get format => IndicatorFormat.price;

  @override
  IndicatorSeries compute(List<KLineEntity> candles) =>
      IndicatorSeries([kamaSeries(candles, period)]);

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      theme.ma30Color;
}

/// Wilder's smoothed average of the median price, moved [shift] candles on.
List<double?> _shiftedSmma(List<KLineEntity> candles, int period, int shift) {
  final out = List<double?>.filled(candles.length, null);
  if (period < 1) return out;
  var average = 0.0;
  for (var i = 0; i < candles.length - shift; i++) {
    final median = (candles[i].high + candles[i].low) / 2;
    if (i < period) {
      average += median / period;
      if (i < period - 1) continue;
    } else {
      average = (average * (period - 1) + median) / period;
    }
    out[i + shift] = average;
  }
  return out;
}

/// Williams Alligator: the jaw (13, moved 8 on), teeth (8, 5) and lips (5, 3).
///
/// The part each line would draw beyond the newest candle is not included.
({List<double?> jaw, List<double?> teeth, List<double?> lips}) alligatorSeries(
  List<KLineEntity> candles,
) => (
  jaw: _shiftedSmma(candles, 13, 8),
  teeth: _shiftedSmma(candles, 8, 5),
  lips: _shiftedSmma(candles, 5, 3),
);

/// Williams Alligator, drawn over the candles.
class AlligatorIndicator extends Indicator {
  /// Creates an Alligator with Williams' own periods.
  AlligatorIndicator({super.colors});

  @override
  IndicatorPlacement get placement => IndicatorPlacement.overlay;

  @override
  String get name => 'ALLIGATOR';

  @override
  String get label => 'ALLIGATOR';

  @override
  List<IndicatorLine> get lines => const [
    IndicatorLine('Jaw'),
    IndicatorLine('Teeth'),
    IndicatorLine('Lips'),
  ];

  @override
  List<Object?> get settings => const [];

  @override
  IndicatorFormat get format => IndicatorFormat.price;

  @override
  IndicatorSeries compute(List<KLineEntity> candles) {
    final lines = alligatorSeries(candles);
    return IndicatorSeries([lines.jaw, lines.teeth, lines.lips]);
  }

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      [theme.ma10Color, theme.dnColor, theme.upColor][line];
}

/// Ehlers' Fisher Transform of the median price over [period] candles, with
/// the trigger line: the transform one candle back.
({List<double?> fisher, List<double?> trigger}) fisherSeries(
  List<KLineEntity> candles,
  int period,
) {
  final fisher = List<double?>.filled(candles.length, null);
  final trigger = List<double?>.filled(candles.length, null);
  if (period < 1) return (fisher: fisher, trigger: trigger);
  final median = [for (final c in candles) (c.high + c.low) / 2];
  var value = 0.0;
  var previous = 0.0;
  for (var i = period - 1; i < candles.length; i++) {
    var high = median[i];
    var low = median[i];
    for (var k = i - period + 1; k < i; k++) {
      high = math.max(high, median[k]);
      low = math.min(low, median[k]);
    }
    final position = high == low ? 0.0 : (median[i] - low) / (high - low) - 0.5;
    value = (0.66 * position + 0.67 * value).clamp(-0.999, 0.999);
    final result = 0.5 * math.log((1 + value) / (1 - value)) + 0.5 * previous;
    if (i >= period) trigger[i] = previous;
    fisher[i] = previous = result;
  }
  return (fisher: fisher, trigger: trigger);
}

/// Fisher Transform, in its own pane around a zero guide.
class FisherIndicator extends Indicator {
  /// Creates a Fisher Transform over [period] candles.
  FisherIndicator({this.period = 9, super.colors});

  /// How many candles the price is placed within.
  final int period;

  @override
  IndicatorPlacement get placement => IndicatorPlacement.pane;

  @override
  String get name => 'FISHER';

  @override
  String get label => 'FISHER($period)';

  @override
  List<IndicatorLine> get lines => const [
    IndicatorLine('Fisher'),
    IndicatorLine('Trigger'),
  ];

  @override
  List<Object?> get settings => [period];

  @override
  List<double> get guides => const [0];

  @override
  IndicatorSeries compute(List<KLineEntity> candles) {
    final result = fisherSeries(candles, period);
    return IndicatorSeries([result.fisher, result.trigger]);
  }

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      line == 0 ? theme.kColor : theme.dColor;
}

/// Accumulation/Distribution line: a running total of volume, weighted by where
/// in its range each candle closed. A candle with no range adds nothing.
List<double?> accumulationDistributionSeries(List<KLineEntity> candles) {
  var total = 0.0;
  return [
    for (final c in candles)
      total += c.high == c.low
          ? 0.0
          : ((c.close - c.low) - (c.high - c.close)) / (c.high - c.low) * c.vol,
  ];
}

/// Accumulation/Distribution, in its own pane.
class AccumulationDistributionIndicator extends Indicator {
  /// Creates an Accumulation/Distribution line.
  AccumulationDistributionIndicator({Color? color})
    : super(colors: color == null ? null : [color]);

  @override
  IndicatorPlacement get placement => IndicatorPlacement.pane;

  @override
  String get name => 'AD';

  @override
  String get label => 'A/D';

  @override
  List<IndicatorLine> get lines => const [IndicatorLine('A/D')];

  @override
  List<Object?> get settings => const [];

  @override
  IndicatorFormat get format => IndicatorFormat.compact;

  @override
  IndicatorSeries compute(List<KLineEntity> candles) =>
      IndicatorSeries([accumulationDistributionSeries(candles)]);

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      theme.rocColor;
}
