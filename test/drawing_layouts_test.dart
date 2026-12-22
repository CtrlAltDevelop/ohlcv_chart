import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ohlcv_chart/ohlcv_chart.dart';

void main() {
  ChartDrawings sample(double price) =>
      ChartDrawings([HorizontalLine(price: price)]);

  test('keeps a separate set of drawings per key', () {
    final layouts = DrawingLayouts()
      ..save('BTC/1h', sample(1))
      ..save('ETH/1h', sample(2));

    expect(layouts.keys, ['BTC/1h', 'ETH/1h']);
    expect(layouts.load('BTC/1h')!.horizontalLines.single.price, 1);
    expect(layouts.load('missing'), isNull);
  });

  test('a saved layout is a snapshot, not a live reference', () {
    final drawings = sample(1);
    final layouts = DrawingLayouts()..save('a', drawings);
    drawings.all.clear();

    expect(layouts.load('a')!.length, 1);
  });

  test('restores from a JSON string and ignores a corrupt one', () {
    final layouts = DrawingLayouts()..save('a', sample(7));
    final restored = DrawingLayouts.decode(layouts.encode());

    expect(restored.load('a')!.horizontalLines.single.price, 7);
    expect(DrawingLayouts.decode('not json').keys, isEmpty);
    expect(DrawingLayouts.decode(jsonEncode([1, 2])).keys, isEmpty);
  });

  test('remove drops a layout', () {
    final layouts = DrawingLayouts()..save('a', sample(1));
    expect(layouts.remove('a'), isTrue);
    expect(layouts.remove('a'), isFalse);
  });

  test('out-of-range numbers fall back instead of throwing', () {
    for (final field in [
      '"startTime":1e999',
      '"startTime":1e30',
      '"color":1e999',
      '"price":1e999',
      '"thickness":-1e999',
    ]) {
      final layouts = DrawingLayouts.decode(
        '{"a":{"drawings":[{"type":"horizontal",$field}]}}',
      );
      expect(layouts.load('a')!.length, 1, reason: field);
      expect(layouts.encode, returnsNormally, reason: field);
    }
  });
}
