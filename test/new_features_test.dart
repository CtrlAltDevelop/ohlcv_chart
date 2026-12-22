import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ohlcv_chart/ohlcv_chart.dart';

import 'test_utils.dart';

KLineEntity _bar(double open, double high, double low, double close, int i) =>
    candle(close, open: open, high: high, low: low, minute: i);

void main() {
  final ramp = candles([for (var i = 0; i < 80; i++) 100.0 + i]);
  final flat = candles(List.filled(80, 100));

  test('F1 finds engulfing, doji, hammer and morning star', () {
    CandlePattern? last(List<KLineEntity> bars) {
      final found = detectCandlePatterns(bars);
      return found.isNotEmpty && found.last.index == bars.length - 1
          ? found.last.pattern
          : null;
    }

    expect(
      last([_bar(10, 10.5, 8.5, 9, 0), _bar(8.8, 11, 8.7, 10.5, 1)]),
      CandlePattern.bullishEngulfing,
    );
    expect(last([_bar(10, 11, 9, 10.05, 0)]), CandlePattern.doji);
    expect(
      last([
        _bar(20, 21, 19, 19.5, 0),
        _bar(18, 19, 17, 17.5, 1),
        _bar(16, 17, 15, 15.5, 2),
        _bar(15, 15.7, 13, 15.6, 3),
      ]),
      CandlePattern.hammer,
    );
    expect(
      last([
        _bar(20, 20.2, 14.8, 15, 0),
        _bar(14.5, 15, 14, 14.6, 1),
        _bar(15, 19.2, 14.9, 19, 2),
      ]),
      CandlePattern.morningStar,
    );
    expect(detectCandlePatterns(const []), isEmpty);

    final indicator = CandlePatternIndicator();
    final series = indicator.compute([_bar(10, 11, 9, 10.05, 0)]);
    expect(series.lines.single.single, 11);
    expect(indicator.markerLabel(0, 0), 'Doji');
  });

  test('F2 squeeze is on in a flat market and momentum follows a trend', () {
    final quiet = SqueezeMomentumIndicator().compute(flat);
    expect(quiet.lines[1].last, 0);
    expect(quiet.lines[0][37], isNull);
    expect(quiet.lines[0].last, closeTo(0, 1e-9));
    final trend = SqueezeMomentumIndicator().compute(ramp);
    // close - ((high + low) / 2 + average) / 2 is constant on a steady ramp.
    expect(trend.lines[0].last, closeTo(9.5, 1e-9));
    expect(trend.lines[1].last, isNull);
  });

  test('F3 KAMA tracks a trend and holds still when flat', () {
    expect(kamaSeries(ramp, 10)[9], isNull);
    expect(kamaSeries(ramp, 10).last, closeTo(ramp.last.close - 1.25, 0.01));
    expect(kamaSeries(flat, 10).last, 100);
  });

  test('F4 alligator lines are moved forward', () {
    final lines = alligatorSeries(flat);
    expect(lines.jaw[19], isNull);
    expect(lines.jaw[20], closeTo(100, 1e-9));
    expect(lines.lips[7], closeTo(100, 1e-9));
    expect(alligatorSeries(candles([1, 2])).jaw, [null, null]);
  });

  test('F5 Fisher is positive in a rise and trigger lags one candle', () {
    final series = fisherSeries(ramp, 9);
    expect(series.fisher.last, greaterThan(1));
    expect(series.trigger.last, series.fisher[ramp.length - 2]);
    expect(fisherSeries(flat, 9).fisher.last, 0);
  });

  test('F6 accumulation adds volume on a close at the high', () {
    expect(
      accumulationDistributionSeries([
        _bar(1, 2, 1, 2, 0),
        _bar(2, 2, 2, 2, 1),
        _bar(2, 3, 1, 1, 2),
      ]),
      [100, 100, 0],
    );
  });

  test('F2-F6 and patterns are in the catalog', () {
    for (final name in ['SQZ', 'KAMA', 'ALLIGATOR', 'FISHER', 'AD', 'CDL']) {
      final type = indicatorCatalog.singleWhere((t) => t.name == name);
      expect(indicatorFromJson(indicatorToJson(type.create())!), type.create());
    }
  });

  test('F7 finds the levels price keeps turning at', () {
    final data = candles([
      for (var i = 0; i < 60; i++) 100.0 + (i % 20 < 10 ? i % 20 : 20 - i % 20),
    ]);
    final levels = autoSupportResistance(data);

    expect(levels.map((l) => l.price), [99, 111]);
    expect(levels.map((l) => l.title), ['Support', 'Resistance']);
    expect(autoSupportResistance(const []), isEmpty);
  });

  test('F8 reads back what candlesToCsv writes', () {
    final data = candles([1, 2]);
    final back = candlesFromCsv(
      candlesToCsv(data, indicators: [MacdIndicator()]),
    );

    expect(back.map((c) => c.toJson()), data.map((c) => c.toJson()));
    final epoch = candlesFromCsv(
      '\uFEFFDate,Close,Open,High,Low\r\n0,"4",1,5,1\r\n\r\n',
    ).single;
    expect(epoch.dateTime, DateTime.utc(1970));
    expect((epoch.close, epoch.vol), (4, 0));
    expect(candlesFromCsv(''), isEmpty);
    expect(() => candlesFromCsv('time,open'), throwsFormatException);
    expect(
      () => candlesFromCsv('time,open,high,low,close\n0,x,1,1,1'),
      throwsFormatException,
    );
  });

  Widget host(Widget chart) => MaterialApp(
    home: Scaffold(body: SizedBox(width: 600, height: 400, child: chart)),
  );

  testWidgets('F9 keys pan and zoom a focused chart', (tester) async {
    final controller = KChartController();
    await tester.pumpWidget(
      host(
        KChartWidget(
          candles(rampThenFall(300)),
          ChartColors(),
          controller: controller,
          keyboardNavigation: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.byType(KChartWidget)));
    await tester.pumpAndSettle();
    final newest = controller.visibleRange!.lastIndex;
    final oldestShown = controller.visibleRange!.firstIndex;

    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    await press(LogicalKeyboardKey.arrowLeft);
    expect(controller.visibleRange!.firstIndex, lessThan(oldestShown));
    await press(LogicalKeyboardKey.home);
    expect(controller.visibleRange!.firstIndex, 0);
    await press(LogicalKeyboardKey.end);
    expect(controller.visibleRange!.lastIndex, newest);
    await press(LogicalKeyboardKey.arrowUp);
    expect(controller.scale, closeTo(1.2, 1e-9));
    await press(LogicalKeyboardKey.minus);
    expect(controller.scale, closeTo(1, 1e-9));
  });

  testWidgets('F10 announces the candles in view', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      host(
        KChartWidget(
          candles(rampThenFall(300)),
          ChartColors(),
          semanticSummary: chartSummary,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsLabel(RegExp(r'Candlestick chart, \d+ candles.*Latest')),
      findsOneWidget,
    );
    handle.dispose();
  });
}
