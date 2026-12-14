import 'package:flutter_test/flutter_test.dart';
import 'package:ohlcv_chart/ohlcv_chart.dart';

import 'test_utils.dart';

void main() {
  test('candlesToCsv writes a header and one row per candle', () {
    final csv = candlesToCsv(candles([10, 11]));
    final rows = csv.trim().split('\n');

    expect(rows.first, 'time,open,high,low,close,volume');
    expect(rows, hasLength(3));
    expect(rows[1], startsWith('2024-01-01T00:00:00.000Z,10.0,11.0,9.0,10.0'));
  });

  test('indicator columns are appended and blank before they warm up', () {
    final data = candles([for (var i = 0; i < 6; i++) 10.0 + i]);
    final csv = candlesToCsv(data, indicators: [MaIndicator(period: 3)]);
    final rows = csv.trim().split('\n');

    expect(rows.first, endsWith(',MA(3)'));
    expect(rows[1], endsWith(','));
    expect(rows.last, endsWith(',14.0'));
  });
}
