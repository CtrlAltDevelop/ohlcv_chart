import 'package:flutter_test/flutter_test.dart';
import 'package:ohlcv_chart/ohlcv_chart.dart';

import 'test_utils.dart';

void main() {
  test('quotes headers that contain commas', () {
    final header = candlesToCsv(
      candles([1, 2]),
      indicators: [MacdIndicator()],
    ).split('\n').first;

    expect(header, contains('"MACD(12,26,9) '));
    expect(header, startsWith('time,open,high,low,close,volume,'));
  });
}
