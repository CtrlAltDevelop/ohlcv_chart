import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' show Color;

import '../chart_style.dart';
import '../entity/k_line_entity.dart';
import 'indicator.dart';
import 'series_math.dart' show atrSeries, graftTail, trueRange;

/// Chandelier Exit: trailing stops hung from the highest high and the lowest
/// low of the last [period] candles by [multiplier] times the ATR.
///
/// Returns the long stop (below the high) and the short stop (above the low).
({List<double?> long, List<double?> short}) chandelierSeries(
  List<KLineEntity> candles,
  int period,
  double multiplier,
) {
  final atr = atrSeries(candles, period);
  final long = List<double?>.filled(candles.length, null);
  final short = List<double?>.filled(candles.length, null);
  for (var i = period - 1; i < candles.length; i++) {
    final range = atr[i];
    if (range == null) continue;
    var high = candles[i].high;
    var low = candles[i].low;
    for (var k = i - period + 1; k < i; k++) {
      if (candles[k].high > high) high = candles[k].high;
      if (candles[k].low < low) low = candles[k].low;
    }
    long[i] = high - multiplier * range;
    short[i] = low + multiplier * range;
  }
  return (long: long, short: short);
}

/// Chandelier Exit, drawn over the candles: a long and a short trailing stop.
class ChandelierExitIndicator extends Indicator {
  /// Creates a Chandelier Exit over [period] candles.
  ChandelierExitIndicator({
    this.period = 22,
    this.multiplier = 3,
    super.colors,
  });

  /// How many candles the extreme and the ATR cover.
  final int period;

  /// How many ATRs the stop hangs from the extreme.
  final double multiplier;

  @override
  IndicatorPlacement get placement => IndicatorPlacement.overlay;

  @override
  String get name => 'CHANDELIER';

  @override
  String get label => 'CHANDELIER($period,$multiplier)';

  @override
  List<IndicatorLine> get lines => [
    IndicatorLine('Long'),
    IndicatorLine('Short'),
  ];

  @override
  List<Object?> get settings => [period, multiplier];

  @override
  IndicatorFormat get format => IndicatorFormat.price;

  @override
  IndicatorSeries compute(List<KLineEntity> candles) {
    final stops = chandelierSeries(candles, period, multiplier);
    return IndicatorSeries([stops.long, stops.short]);
  }

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      line == 0 ? theme.aroonUpColor : theme.aroonDownColor;
}

/// Choppiness Index, 0 to 100: high when price chops sideways, low in a trend.
///
/// A window whose highest high equals its lowest low has no range to measure
/// against, so it is left null.
List<double?> choppinessSeries(List<KLineEntity> candles, int period) {
  final out = List<double?>.filled(candles.length, null);
  if (period < 2) return out;
  final range = [
    for (var i = 0; i < candles.length; i++)
      i == 0
          ? candles[i].high - candles[i].low
          : trueRange(candles[i], candles[i - 1]),
  ];
  for (var i = period - 1; i < candles.length; i++) {
    var high = candles[i].high;
    var low = candles[i].low;
    var total = 0.0;
    for (var k = i - period + 1; k <= i; k++) {
      total += range[k];
      if (candles[k].high > high) high = candles[k].high;
      if (candles[k].low < low) low = candles[k].low;
    }
    if (high == low) continue;
    out[i] = 100 * math.log(total / (high - low)) / math.log(period);
  }
  return out;
}

/// Choppiness Index, in its own pane with guides at 38.2 and 61.8.
class ChoppinessIndicator extends Indicator {
  /// Creates a Choppiness Index over [period] candles.
  ChoppinessIndicator({this.period = 14, Color? color})
    : super(colors: color == null ? null : [color]);

  /// How many candles the true range is summed over.
  final int period;

  @override
  IndicatorPlacement get placement => IndicatorPlacement.pane;

  @override
  String get name => 'CHOP';

  @override
  String get label => 'CHOP($period)';

  @override
  List<IndicatorLine> get lines => [IndicatorLine('CHOP')];

  @override
  List<Object?> get settings => [period];

  @override
  List<double> get guides => const [38.2, 61.8];

  @override
  (double, double)? get fixedRange => (0, 100);

  @override
  IndicatorSeries compute(List<KLineEntity> candles) =>
      IndicatorSeries([choppinessSeries(candles, period)]);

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
      (slice) => choppinessSeries(slice, period),
    ),
  ]);

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      theme.rocColor;
}

/// Force Index: the change in close times volume, smoothed by an EMA of
/// [period]. Null on the first candle, which has no previous close.
List<double?> forceIndexSeries(List<KLineEntity> candles, int period) {
  final out = List<double?>.filled(candles.length, null);
  if (candles.length < 2 || period < 1) return out;
  final weight = 2 / (period + 1);
  double? smoothed;
  for (var i = 1; i < candles.length; i++) {
    final raw = (candles[i].close - candles[i - 1].close) * candles[i].vol;
    smoothed = smoothed == null ? raw : smoothed + (raw - smoothed) * weight;
    out[i] = smoothed;
  }
  return out;
}

/// Force Index, in its own pane around a zero guide.
class ForceIndexIndicator extends Indicator {
  /// Creates a Force Index smoothed over [period] candles.
  ForceIndexIndicator({this.period = 13, Color? color})
    : super(colors: color == null ? null : [color]);

  /// The EMA length applied to the raw force.
  final int period;

  @override
  IndicatorPlacement get placement => IndicatorPlacement.pane;

  @override
  String get name => 'FORCE';

  @override
  String get label => 'FORCE($period)';

  @override
  List<IndicatorLine> get lines => [IndicatorLine('FORCE')];

  @override
  List<Object?> get settings => [period];

  @override
  List<double> get guides => const [0];

  @override
  bool get includeZero => true;

  @override
  IndicatorSeries compute(List<KLineEntity> candles) =>
      IndicatorSeries([forceIndexSeries(candles, period)]);

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      theme.ma5Color;
}

/// Ulcer Index: the root mean square of the percentage drawdown from the
/// highest close of the last [period] candles, measured over [period] candles.
///
/// It needs `2 * period - 1` candles before the first value.
List<double?> ulcerSeries(List<KLineEntity> candles, int period) {
  final out = List<double?>.filled(candles.length, null);
  if (period < 1) return out;
  final drawdown = List<double>.filled(candles.length, 0);
  for (var i = period - 1; i < candles.length; i++) {
    var top = candles[i].close;
    for (var k = i - period + 1; k < i; k++) {
      if (candles[k].close > top) top = candles[k].close;
    }
    drawdown[i] = top == 0 ? 0 : 100 * (candles[i].close - top) / top;
  }
  for (var i = 2 * period - 2; i < candles.length; i++) {
    var squares = 0.0;
    for (var k = i - period + 1; k <= i; k++) {
      squares += drawdown[k] * drawdown[k];
    }
    out[i] = math.sqrt(squares / period);
  }
  return out;
}

/// Ulcer Index, in its own pane: how deep and how long price sinks from highs.
class UlcerIndexIndicator extends Indicator {
  /// Creates an Ulcer Index over [period] candles.
  UlcerIndexIndicator({this.period = 14, Color? color})
    : super(colors: color == null ? null : [color]);

  /// How many candles the high and the average cover.
  final int period;

  @override
  IndicatorPlacement get placement => IndicatorPlacement.pane;

  @override
  String get name => 'ULCER';

  @override
  String get label => 'ULCER($period)';

  @override
  List<IndicatorLine> get lines => [IndicatorLine('ULCER')];

  @override
  List<Object?> get settings => [period];

  @override
  bool get includeZero => true;

  @override
  IndicatorSeries compute(List<KLineEntity> candles) =>
      IndicatorSeries([ulcerSeries(candles, period)]);

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      theme.aroonDownColor;
}

List<double> _emaOfValues(List<double> values, int period) {
  final weight = 2 / (period + 1);
  final out = <double>[];
  for (final value in values) {
    out.add(out.isEmpty ? value : out.last + (value - out.last) * weight);
  }
  return out;
}

/// Double exponential moving average of the closes: `2 * EMA - EMA(EMA)`.
///
/// Null until the nested averages have `2 * period - 1` candles behind them.
List<double?> demaSeries(List<KLineEntity> candles, int period) {
  final first = _emaOfValues([for (final c in candles) c.close], period);
  final second = _emaOfValues(first, period);
  return List<double?>.generate(
    candles.length,
    (i) => period < 1 || i < 2 * period - 2 ? null : 2 * first[i] - second[i],
  );
}

/// Triple exponential moving average of the closes:
/// `3 * EMA - 3 * EMA(EMA) + EMA(EMA(EMA))`.
///
/// Null until the nested averages have `3 * period - 2` candles behind them.
List<double?> temaSeries(List<KLineEntity> candles, int period) {
  final first = _emaOfValues([for (final c in candles) c.close], period);
  final second = _emaOfValues(first, period);
  final third = _emaOfValues(second, period);
  return List<double?>.generate(
    candles.length,
    (i) => period < 1 || i < 3 * period - 3
        ? null
        : 3 * first[i] - 3 * second[i] + third[i],
  );
}

/// Double exponential moving average, drawn over the candles.
class DemaIndicator extends Indicator {
  /// Creates a DEMA over [period] candles.
  DemaIndicator({this.period = 20, Color? color})
    : super(colors: color == null ? null : [color]);

  /// How many candles each nested average covers.
  final int period;

  @override
  IndicatorPlacement get placement => IndicatorPlacement.overlay;

  @override
  String get name => 'DEMA';

  @override
  String get label => 'DEMA($period)';

  @override
  List<IndicatorLine> get lines => [IndicatorLine('DEMA')];

  @override
  List<Object?> get settings => [period];

  @override
  IndicatorFormat get format => IndicatorFormat.price;

  @override
  IndicatorSeries compute(List<KLineEntity> candles) =>
      IndicatorSeries([demaSeries(candles, period)]);

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      theme.getEMAColor(ordinal);
}

/// Triple exponential moving average, drawn over the candles.
class TemaIndicator extends Indicator {
  /// Creates a TEMA over [period] candles.
  TemaIndicator({this.period = 20, Color? color})
    : super(colors: color == null ? null : [color]);

  /// How many candles each nested average covers.
  final int period;

  @override
  IndicatorPlacement get placement => IndicatorPlacement.overlay;

  @override
  String get name => 'TEMA';

  @override
  String get label => 'TEMA($period)';

  @override
  List<IndicatorLine> get lines => [IndicatorLine('TEMA')];

  @override
  List<Object?> get settings => [period];

  @override
  IndicatorFormat get format => IndicatorFormat.price;

  @override
  IndicatorSeries compute(List<KLineEntity> candles) =>
      IndicatorSeries([temaSeries(candles, period)]);

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      theme.getEMAColor(ordinal);
}
