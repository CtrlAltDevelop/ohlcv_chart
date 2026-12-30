import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' show Color;

import '../chart_style.dart';
import '../entity/k_line_entity.dart';
import 'indicator.dart';
import 'series_math.dart' show graftTail;

/// Relative volume: each candle's volume over the average of the [period]
/// candles before it. 2 means twice as busy as usual.
///
/// Null until [period] earlier candles exist, or where they traded nothing.
List<double?> relativeVolumeSeries(List<KLineEntity> candles, int period) {
  final out = List<double?>.filled(candles.length, null);
  if (period < 1) return out;
  for (var i = period; i < candles.length; i++) {
    var total = 0.0;
    for (var k = i - period; k < i; k++) {
      total += candles[k].vol;
    }
    if (total > 0) out[i] = candles[i].vol * period / total;
  }
  return out;
}

/// Historical volatility: the standard deviation of the last [period] log
/// returns, annualised by [periodsPerYear] and written as a percentage.
///
/// Use 252 for daily stock candles, 365 for daily crypto. Null where a close in
/// the window is not above zero.
List<double?> historicalVolatilitySeries(
  List<KLineEntity> candles,
  int period, {
  int periodsPerYear = 252,
}) {
  final out = List<double?>.filled(candles.length, null);
  if (period < 2 || periodsPerYear < 1) return out;
  final returns = List<double?>.generate(candles.length, (i) {
    if (i == 0) return null;
    final ratio = candles[i].close / candles[i - 1].close;
    return ratio > 0 && ratio.isFinite ? math.log(ratio) : null;
  });
  final window = List<double>.filled(period, 0);
  for (var i = period; i < candles.length; i++) {
    var mean = 0.0;
    var complete = true;
    for (var k = 0; k < period; k++) {
      final value = returns[i - period + 1 + k];
      if (value == null) {
        complete = false;
        break;
      }
      window[k] = value;
      mean += value;
    }
    if (!complete) continue;
    mean /= period;
    var squared = 0.0;
    for (final value in window) {
      squared += (value - mean) * (value - mean);
    }
    out[i] = math.sqrt(squared / (period - 1) * periodsPerYear) * 100;
  }
  return out;
}

/// Larry Williams' Ultimate Oscillator, 0 to 100: buying pressure over three
/// windows, the shortest weighted most.
List<double?> ultimateOscillatorSeries(
  List<KLineEntity> candles, {
  int short = 7,
  int medium = 14,
  int long = 28,
}) {
  final out = List<double?>.filled(candles.length, null);
  if (short < 1 || medium < 1 || long < 1) return out;
  final pressure = List<double>.filled(candles.length, 0);
  final range = List<double>.filled(candles.length, 0);
  for (var i = 1; i < candles.length; i++) {
    final previous = candles[i - 1].close;
    final low = math.min(candles[i].low, previous);
    pressure[i] = candles[i].close - low;
    range[i] = math.max(candles[i].high, previous) - low;
  }
  double? average(int i, int period) {
    var bought = 0.0;
    var total = 0.0;
    for (var k = i - period + 1; k <= i; k++) {
      bought += pressure[k];
      total += range[k];
    }
    return total == 0 ? null : bought / total;
  }

  final widest = math.max(short, math.max(medium, long));
  for (var i = widest; i < candles.length; i++) {
    final a = average(i, short);
    final b = average(i, medium);
    final c = average(i, long);
    if (a == null || b == null || c == null) continue;
    out[i] = 100 * (4 * a + 2 * b + c) / 7;
  }
  return out;
}

/// Relative volume (RVOL), in its own pane with a guide at 1.
class RelativeVolumeIndicator extends Indicator {
  /// Creates a relative volume against the [period] candles before each one.
  RelativeVolumeIndicator({this.period = 20, Color? color})
    : super(colors: color == null ? null : [color]);

  /// How many earlier candles make the average.
  final int period;

  @override
  IndicatorPlacement get placement => IndicatorPlacement.pane;

  @override
  String get name => 'RVOL';

  @override
  String get label => 'RVOL($period)';

  @override
  List<IndicatorLine> get lines => [
    IndicatorLine('RVOL', shape: IndicatorShape.histogram),
  ];

  @override
  List<Object?> get settings => [period];

  @override
  List<double> get guides => const [1];

  @override
  bool get includeZero => true;

  @override
  IndicatorSeries compute(List<KLineEntity> candles) =>
      IndicatorSeries([relativeVolumeSeries(candles, period)]);

  @override
  IndicatorSeries? extendSeries(
    List<KLineEntity> candles,
    IndicatorSeries previous,
    int from,
  ) => IndicatorSeries([
    graftTail(
      candles,
      previous.lines[0],
      from,
      period,
      (slice) => relativeVolumeSeries(slice, period),
    ),
  ]);

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      theme.rocColor;
}

/// Annualised historical volatility in percent, in its own pane.
class HistoricalVolatilityIndicator extends Indicator {
  /// Creates a historical volatility over [period] returns.
  HistoricalVolatilityIndicator({
    this.period = 20,
    this.periodsPerYear = 252,
    Color? color,
  }) : super(colors: color == null ? null : [color]);

  /// How many returns the deviation covers.
  final int period;

  /// How many candles make a year, which sets the annualisation.
  final int periodsPerYear;

  @override
  IndicatorPlacement get placement => IndicatorPlacement.pane;

  @override
  String get name => 'HV';

  @override
  String get label => 'HV($period)';

  @override
  List<IndicatorLine> get lines => [IndicatorLine('HV')];

  @override
  List<Object?> get settings => [period, periodsPerYear];

  @override
  IndicatorSeries compute(List<KLineEntity> candles) => IndicatorSeries([
    historicalVolatilitySeries(candles, period, periodsPerYear: periodsPerYear),
  ]);

  @override
  IndicatorSeries? extendSeries(
    List<KLineEntity> candles,
    IndicatorSeries previous,
    int from,
  ) => IndicatorSeries([
    graftTail(
      candles,
      previous.lines[0],
      from,
      period,
      (slice) => historicalVolatilitySeries(
        slice,
        period,
        periodsPerYear: periodsPerYear,
      ),
    ),
  ]);

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      theme.rocColor;
}

/// The Ultimate Oscillator, in its own pane with guides at 30 and 70.
class UltimateOscillatorIndicator extends Indicator {
  /// Creates an Ultimate Oscillator over three windows.
  UltimateOscillatorIndicator({
    this.short = 7,
    this.medium = 14,
    this.long = 28,
    Color? color,
  }) : super(colors: color == null ? null : [color]);

  /// The fastest window, weighted 4.
  final int short;

  /// The middle window, weighted 2.
  final int medium;

  /// The slowest window, weighted 1.
  final int long;

  @override
  IndicatorPlacement get placement => IndicatorPlacement.pane;

  @override
  String get name => 'UO';

  @override
  String get label => 'UO($short,$medium,$long)';

  @override
  List<IndicatorLine> get lines => [IndicatorLine('UO')];

  @override
  List<Object?> get settings => [short, medium, long];

  @override
  List<double> get guides => const [30, 70];

  @override
  (double, double)? get fixedRange => (0, 100);

  @override
  IndicatorSeries compute(List<KLineEntity> candles) => IndicatorSeries([
    ultimateOscillatorSeries(candles, short: short, medium: medium, long: long),
  ]);

  @override
  IndicatorSeries? extendSeries(
    List<KLineEntity> candles,
    IndicatorSeries previous,
    int from,
  ) => IndicatorSeries([
    graftTail(
      candles,
      previous.lines[0],
      from,
      math.max(short, math.max(medium, long)),
      (slice) => ultimateOscillatorSeries(
        slice,
        short: short,
        medium: medium,
        long: long,
      ),
    ),
  ]);

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      theme.rocColor;
}
