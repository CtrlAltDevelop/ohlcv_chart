import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:ohlcv_chart/ohlcv_chart.dart';

import 'test_utils.dart';

void main() {
  final ramp = candles([for (var i = 0; i < 80; i++) 100.0 + i]);

  group('Chandelier Exit', () {
    test('long stop trails the highest high by multiplier times ATR', () {
      final series = ChandelierExitIndicator(
        period: 10,
        multiplier: 3,
      ).compute(ramp);
      final atr = AtrIndicator(period: 10).compute(ramp).lines[0].last!;

      expect(series.lines[0][8], isNull);
      expect(series.lines[0].last!, closeTo(ramp.last.high - 3 * atr, 1e-9));
      expect(series.lines[1].last!, closeTo(ramp[70].low + 3 * atr, 1e-9));
    });

    test('is distinguished by its settings and listed in the catalog', () {
      expect(
        ChandelierExitIndicator(period: 10),
        isNot(equals(ChandelierExitIndicator(period: 22))),
      );
      expect(indicatorCatalog.any((t) => t.name == 'CHANDELIER'), isTrue);
    });
  });
}
