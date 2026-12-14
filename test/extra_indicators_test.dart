import 'package:flutter_test/flutter_test.dart';
import 'package:ohlcv_chart/ohlcv_chart.dart';

import 'test_utils.dart';

void main() {
  final data = candles([for (var i = 0; i < 80; i++) 100.0 + i]);

  group('HMA', () {
    test('tracks a straight ramp with almost no lag', () {
      final series = HmaIndicator(period: 16).compute(data).lines[0];

      expect(series.first, isNull);
      // A plain 16-period average would trail by 5; the Hull trails by under 1.
      expect(series.last!, closeTo(data.last.close, 1));
    });

    test('is distinguished by its period and listed in the catalog', () {
      expect(HmaIndicator(period: 9), isNot(equals(HmaIndicator(period: 16))));
      expect(indicatorCatalog.any((t) => t.name == 'HMA'), isTrue);
    });
  });

  group('CMF', () {
    test('is +1 when every candle closes on its high', () {
      final up = [
        for (var i = 0; i < 30; i++)
          candle(10, open: 9, high: 10, low: 8, minute: i),
      ];
      final cmf = CmfIndicator(period: 20).compute(up).lines[0];

      expect(cmf[18], isNull);
      expect(cmf.last, closeTo(1, 1e-9));
    });

    test('is zero for a zero-range candle rather than dividing by it', () {
      final flat = [
        for (var i = 0; i < 30; i++)
          candle(10, open: 10, high: 10, low: 10, minute: i),
      ];
      expect(CmfIndicator(period: 5).compute(flat).lines[0].last, 0);
    });
  });

  group('Vortex', () {
    test('+VI beats -VI in an uptrend', () {
      final series = VortexIndicator(period: 14).compute(data);

      expect(series.lines[0].last!, greaterThan(series.lines[1].last!));
    });

    test('is in the catalog', () {
      expect(indicatorCatalog.any((t) => t.name == 'VORTEX'), isTrue);
    });
  });
}
