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

  group('Choppiness Index', () {
    test('reads low in a clean trend and high in a sideways market', () {
      final trend = ChoppinessIndicator(period: 14).compute(ramp).lines[0];
      final sideways = candles([
        for (var i = 0; i < 80; i++) i.isEven ? 100.0 : 101.0,
      ]);
      final chop = ChoppinessIndicator(period: 14).compute(sideways).lines[0];

      expect(trend[12], isNull);
      expect(trend.last!, lessThan(38.2));
      expect(chop.last!, greaterThan(61.8));
    });

    test('is null rather than dividing by a zero range', () {
      final flat = [
        for (var i = 0; i < 20; i++)
          candle(10, open: 10, high: 10, low: 10, minute: i),
      ];
      expect(
        ChoppinessIndicator(period: 5).compute(flat).lines[0].last,
        isNull,
      );
    });

    test('is in the catalog', () {
      expect(indicatorCatalog.any((t) => t.name == 'CHOP'), isTrue);
    });
  });

  group('Force Index', () {
    test('is smoothed price change times volume', () {
      final series = ForceIndexIndicator(period: 1).compute(ramp).lines[0];

      expect(series.first, isNull);
      // Each close rises by 1 on a volume of 100.
      expect(series.last, closeTo(100, 1e-9));
    });

    test('is negative while price falls and listed in the catalog', () {
      final falling = candles([for (var i = 0; i < 40; i++) 200.0 - i]);

      expect(
        ForceIndexIndicator(period: 13).compute(falling).lines[0].last!,
        lessThan(0),
      );
      expect(indicatorCatalog.any((t) => t.name == 'FORCE'), isTrue);
    });
  });

  group('Ulcer Index', () {
    test('is zero while price only makes new highs', () {
      final series = UlcerIndexIndicator(period: 14).compute(ramp).lines[0];

      expect(series[25], isNull);
      expect(series.last, closeTo(0, 1e-9));
    });

    test('measures the depth of drawdowns in percent', () {
      // Closes alternate 100/90: every other bar is 10% under its window high.
      final choppy = candles([
        for (var i = 0; i < 60; i++) i.isEven ? 100.0 : 90.0,
      ]);
      final value = UlcerIndexIndicator(period: 10).compute(choppy).lines[0];

      expect(value.last!, closeTo(math.sqrt(5 * 100 / 10), 1e-9));
      expect(indicatorCatalog.any((t) => t.name == 'ULCER'), isTrue);
    });
  });

  group('DEMA and TEMA', () {
    test('track a straight ramp more closely than an EMA', () {
      final close = ramp.last.close;
      final ema = EmaIndicator(period: 10).compute(ramp).lines[0].last!;
      final dema = DemaIndicator(period: 10).compute(ramp).lines[0];
      final tema = TemaIndicator(period: 10).compute(ramp).lines[0];

      expect(dema[17], isNull);
      expect(tema[26], isNull);
      expect((close - dema.last!).abs(), lessThan((close - ema).abs()));
      expect(tema.last!, closeTo(close, 1e-3));
    });

    test('are listed in the catalog and told apart by period', () {
      expect(DemaIndicator(period: 5), isNot(equals(DemaIndicator(period: 9))));
      expect(DemaIndicator(period: 5), isNot(equals(TemaIndicator(period: 5))));
      for (final name in ['DEMA', 'TEMA']) {
        expect(indicatorCatalog.any((t) => t.name == name), isTrue);
      }
    });
  });
}
