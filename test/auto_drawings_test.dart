import 'package:flutter_test/flutter_test.dart';
import 'package:ohlcv_chart/ohlcv_chart.dart';

import 'test_utils.dart';

void main() {
  test('autoTrendLine fits a least-squares line through the closes', () {
    final data = candles([for (var i = 0; i < 10; i++) 100.0 + 2 * i]);
    final line = autoTrendLine(data, from: 0, to: 9)!;

    expect(line.time1, data[0].dateTime);
    expect(line.time2, data[9].dateTime);
    expect(line.price1, closeTo(100, 1e-9));
    expect(line.price2!, closeTo(118, 1e-9));
  });

  test('autoTrendLine needs two candles and clamps its range', () {
    final data = candles([1, 2, 3]);

    expect(autoTrendLine(data, from: 1, to: 1), isNull);
    expect(autoTrendLine(const [], from: 0, to: 5), isNull);
    expect(autoTrendLine(data, from: -5, to: 99)!.time2, data.last.dateTime);
  });

  test('autoFibRetracement anchors the swing low and high in order', () {
    final up = [
      candle(10, high: 11, low: 9, minute: 0),
      candle(20, high: 30, low: 19, minute: 1),
      candle(15, high: 16, low: 14, minute: 2),
    ];
    final rising = autoFibRetracement(up, from: 0, to: 2)!;
    // Low came first: 0 level at the low, 1 level at the high.
    expect(rising.price1, 9);
    expect(rising.price2, 30);

    final down = autoFibRetracement(up.reversed.toList(), from: 0, to: 2)!;
    expect(down.price1, 30);
    expect(down.price2, 9);
  });
}
