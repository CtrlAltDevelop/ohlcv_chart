import 'package:flutter_test/flutter_test.dart';
import 'package:ohlcv_chart/ohlcv_chart.dart';

import 'test_utils.dart';

void main() {
  test('records crossings newest first and caps its size', () {
    final log = AlertLog(capacity: 2);
    for (var i = 0; i < 3; i++) {
      log.record(
        HorizontalLine(price: 100.0 + i, alert: true),
        candle(101.0 + i, minute: i),
      );
    }

    expect(log.entries, hasLength(2));
    expect(log.entries.first.price, 102);
    expect(log.entries.last.price, 101);
  });

  test('notifies listeners and round-trips through JSON', () {
    final log = AlertLog();
    var calls = 0;
    log.addListener(() => calls++);
    log.record(HorizontalLine(price: 5, title: 'Target'), candle(6));

    expect(calls, 1);
    final restored = AlertLog.fromJson(log.toJson());
    expect(restored.entries.single.title, 'Target');
    expect(restored.entries.single.close, 6);

    log.clear();
    expect(log.entries, isEmpty);
    expect(calls, 2);
  });

  test('tear-off fits onDrawingAlert and logs the crossed level', () {
    final log = AlertLog();
    final void Function(ChartLine, KLineEntity, double) report = log.record;
    report(HorizontalLine(price: 5), candle(6), 4.5);

    expect(log.entries.single.price, 4.5);
  });
}
