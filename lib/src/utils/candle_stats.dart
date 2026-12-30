import 'dart:math' as math;

import '../entity/k_line_entity.dart';

/// The headline numbers of a stretch of candles, for a stats bar or a
/// "what happened in this window" panel.
///
/// ```dart
/// KChartWidget(
///   candles,
///   colors,
///   onVisibleRangeChanged: (range) {
///     final stats = CandleStats.of(
///       candles.sublist(range.firstIndex, range.lastIndex + 1),
///     );
///   },
/// );
/// ```
class CandleStats {
  const CandleStats._({
    required this.count,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
    required this.vwap,
    required this.maxDrawdown,
  });

  /// The statistics of [candles], oldest first, or null when there are none.
  static CandleStats? of(List<KLineEntity> candles) {
    if (candles.isEmpty) return null;
    var high = candles.first.high;
    var low = candles.first.low;
    var volume = 0.0;
    var traded = 0.0;
    var peak = candles.first.close;
    var drawdown = 0.0;
    for (final c in candles) {
      high = math.max(high, c.high);
      low = math.min(low, c.low);
      volume += c.vol;
      traded += (c.high + c.low + c.close) / 3 * c.vol;
      peak = math.max(peak, c.close);
      if (peak > 0) drawdown = math.max(drawdown, (peak - c.close) / peak);
    }
    return CandleStats._(
      count: candles.length,
      open: candles.first.open,
      high: high,
      low: low,
      close: candles.last.close,
      volume: volume,
      vwap: volume > 0 ? traded / volume : null,
      maxDrawdown: drawdown,
    );
  }

  /// How many candles were counted.
  final int count;

  /// The first candle's open.
  final double open;

  /// The highest high.
  final double high;

  /// The lowest low.
  final double low;

  /// The last candle's close.
  final double close;

  /// Total volume.
  final double volume;

  /// Volume-weighted average of the typical price, or null without volume.
  final double? vwap;

  /// The deepest fall of a close from the highest close before it, as a
  /// fraction: 0.25 is a 25% drawdown.
  final double maxDrawdown;

  /// [close] less [open].
  double get change => close - open;

  /// [change] as a percentage of [open], or null when [open] is zero.
  double? get changePercent => open == 0 ? null : change / open.abs() * 100;
}
