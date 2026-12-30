import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' show Color;

import '../chart_style.dart';
import '../entity/k_line_entity.dart';
import 'indicator.dart';
import 'series_math.dart' show graftTail, graftTailLines, trueRange;

/// Linearly weighted average of [values] over [period], newest weighted most.
///
/// Null until [period] consecutive values are present.
List<double?> _wma(List<double?> values, int period) {
  final weightSum = period * (period + 1) / 2;
  return List<double?>.generate(values.length, (i) {
    if (i < period - 1) return null;
    var total = 0.0;
    for (var k = 0; k < period; k++) {
      final value = values[i - period + 1 + k];
      if (value == null) return null;
      total += value * (k + 1);
    }
    return total / weightSum;
  });
}

/// Hull moving average of the closes: fast to turn, with little lag.
List<double?> hmaSeries(List<KLineEntity> candles, int period) {
  final closes = <double?>[for (final c in candles) c.close];
  final half = _wma(closes, math.max(1, period ~/ 2));
  final full = _wma(closes, period);
  final raw = <double?>[
    for (var i = 0; i < closes.length; i++)
      half[i] == null || full[i] == null ? null : 2 * half[i]! - full[i]!,
  ];
  return _wma(raw, math.max(1, math.sqrt(period).round()));
}

/// Chaikin money flow: volume-weighted closing location over [period].
///
/// A candle with no range contributes no flow rather than dividing by zero.
List<double?> cmfSeries(List<KLineEntity> candles, int period) {
  final flow = [
    for (final c in candles)
      c.high == c.low
          ? 0.0
          : ((c.close - c.low) - (c.high - c.close)) / (c.high - c.low) * c.vol,
  ];
  return List<double?>.generate(candles.length, (i) {
    if (i < period - 1) return null;
    var flowSum = 0.0;
    var volumeSum = 0.0;
    for (var k = i - period + 1; k <= i; k++) {
      flowSum += flow[k];
      volumeSum += candles[k].vol;
    }
    return volumeSum == 0 ? 0.0 : flowSum / volumeSum;
  });
}

/// Vortex indicator: +VI and -VI, the upward and downward movement over the
/// true range of the last [period] candles.
({List<double?> plus, List<double?> minus}) vortexSeries(
  List<KLineEntity> candles,
  int period,
) {
  final count = candles.length;
  final plusMove = List<double>.filled(count, 0);
  final minusMove = List<double>.filled(count, 0);
  final range = List<double>.filled(count, 0);
  for (var i = 1; i < count; i++) {
    plusMove[i] = (candles[i].high - candles[i - 1].low).abs();
    minusMove[i] = (candles[i].low - candles[i - 1].high).abs();
    range[i] = trueRange(candles[i], candles[i - 1]);
  }
  final plus = List<double?>.filled(count, null);
  final minus = List<double?>.filled(count, null);
  for (var i = period; i < count; i++) {
    var up = 0.0;
    var down = 0.0;
    var total = 0.0;
    for (var k = i - period + 1; k <= i; k++) {
      up += plusMove[k];
      down += minusMove[k];
      total += range[k];
    }
    if (total == 0) continue;
    plus[i] = up / total;
    minus[i] = down / total;
  }
  return (plus: plus, minus: minus);
}

/// Hull moving average, drawn over the candles.
class HmaIndicator extends Indicator {
  /// Creates a Hull moving average over [period] candles.
  HmaIndicator({this.period = 16, Color? color})
    : super(colors: color == null ? null : [color]);

  /// How many candles the average covers.
  final int period;

  @override
  IndicatorPlacement get placement => IndicatorPlacement.overlay;

  @override
  String get name => 'HMA';

  @override
  String get label => 'HMA($period)';

  @override
  List<IndicatorLine> get lines => [IndicatorLine('HMA')];

  @override
  List<Object?> get settings => [period];

  @override
  IndicatorFormat get format => IndicatorFormat.price;

  @override
  IndicatorSeries compute(List<KLineEntity> candles) =>
      IndicatorSeries([hmaSeries(candles, period)]);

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
      period + math.sqrt(period).round(),
      (slice) => hmaSeries(slice, period),
    ),
  ]);

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      theme.ma10Color;
}

/// Chaikin money flow, in its own pane between -1 and 1.
class CmfIndicator extends Indicator {
  /// Creates a Chaikin money flow over [period] candles.
  CmfIndicator({this.period = 20, Color? color})
    : super(colors: color == null ? null : [color]);

  /// How many candles the flow is summed over.
  final int period;

  @override
  IndicatorPlacement get placement => IndicatorPlacement.pane;

  @override
  String get name => 'CMF';

  @override
  String get label => 'CMF($period)';

  @override
  List<IndicatorLine> get lines => [IndicatorLine('CMF')];

  @override
  List<Object?> get settings => [period];

  @override
  List<double> get guides => const [0];

  @override
  bool get includeZero => true;

  @override
  IndicatorSeries compute(List<KLineEntity> candles) =>
      IndicatorSeries([cmfSeries(candles, period)]);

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
      (slice) => cmfSeries(slice, period),
    ),
  ]);

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      theme.rocColor;
}

/// Vortex indicator, in its own pane: +VI and -VI.
class VortexIndicator extends Indicator {
  /// Creates a Vortex over [period] candles.
  VortexIndicator({this.period = 14, super.colors});

  /// How many candles the movement and range are summed over.
  final int period;

  @override
  IndicatorPlacement get placement => IndicatorPlacement.pane;

  @override
  String get name => 'VORTEX';

  @override
  String get label => 'VORTEX($period)';

  @override
  List<IndicatorLine> get lines => [IndicatorLine('+VI'), IndicatorLine('-VI')];

  @override
  List<Object?> get settings => [period];

  @override
  List<double> get guides => const [1];

  @override
  IndicatorSeries compute(List<KLineEntity> candles) {
    final vortex = vortexSeries(candles, period);
    return IndicatorSeries([vortex.plus, vortex.minus]);
  }

  @override
  IndicatorSeries? extendSeries(
    List<KLineEntity> candles,
    IndicatorSeries previous,
    int from,
  ) => IndicatorSeries(
    graftTailLines(candles, previous.lines, from, period, (slice) {
      final vortex = vortexSeries(slice, period);
      return [vortex.plus, vortex.minus];
    }),
  );

  @override
  Color defaultColor(int line, ChartColors theme, int ordinal) =>
      line == 0 ? theme.aroonUpColor : theme.aroonDownColor;
}
