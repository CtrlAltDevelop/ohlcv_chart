import 'entity/k_line_entity.dart';
import 'indicators/indicator.dart';

/// Writes [candles] as CSV: one row per candle, then a column per indicator line.
///
/// Times are UTC-agnostic ISO 8601 as the candle holds them. An indicator value
/// that has not warmed up yet is left blank. Pair it with `exportChartPng` to
/// hand off a chart's picture and its numbers.
String candlesToCsv(
  List<KLineEntity> candles, {
  List<Indicator> indicators = const [],
}) {
  final series = [
    for (final indicator in indicators) indicator.compute(candles),
  ];
  final header = [
    'time',
    'open',
    'high',
    'low',
    'close',
    'volume',
    for (var i = 0; i < indicators.length; i++)
      for (var line = 0; line < series[i].lines.length; line++)
        indicators[i].lines.length == 1
            ? indicators[i].label
            : '${indicators[i].label} ${indicators[i].lines[line].label}',
  ];
  final buffer = StringBuffer(header.map(_csvField).join(','))..write('\n');
  for (var row = 0; row < candles.length; row++) {
    final c = candles[row];
    buffer
      ..write(
        [
          c.dateTime?.toIso8601String() ?? '',
          c.open,
          c.high,
          c.low,
          c.close,
          c.vol,
          for (final s in series)
            for (final values in s.lines) values[row] ?? '',
        ].join(','),
      )
      ..write('\n');
  }
  return buffer.toString();
}

String _csvField(String value) => value.contains(RegExp('[,"\r\n]'))
    ? '"${value.replaceAll('"', '""')}"'
    : value;
