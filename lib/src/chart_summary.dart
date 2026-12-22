import 'entity/k_line_entity.dart';

/// Writes the sentence a screen reader hears for a chart, from the candles in
/// view and the newest one.
typedef ChartSummaryBuilder =
    String Function(List<KLineEntity> visible, KLineEntity latest);

/// The default, English [ChartSummaryBuilder].
///
/// ```dart
/// KChartWidget(candles, colors, semanticSummary: chartSummary);
/// ```
String chartSummary(List<KLineEntity> visible, KLineEntity latest) {
  if (visible.isEmpty) return 'Candlestick chart';
  var high = visible.first.high;
  var low = visible.first.low;
  for (final candle in visible) {
    if (candle.high > high) high = candle.high;
    if (candle.low < low) low = candle.low;
  }
  final from = visible.first.dateTime;
  final to = visible.last.dateTime;
  final period = from == null || to == null
      ? ''
      : ' from ${from.toIso8601String()} to ${to.toIso8601String()}';
  return 'Candlestick chart, ${visible.length} candles$period. '
      'High $high, low $low. Latest price ${latest.close}.';
}
