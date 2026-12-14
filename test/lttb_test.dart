import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:ohlcv_chart/ohlcv_chart.dart';

void main() {
  test('returns the input untouched when it is already small enough', () {
    final values = [1.0, 2.0, 3.0];
    expect(downsampleLttb(values, 10), [0, 1, 2]);
  });

  test('keeps the first and last points and hits the target count', () {
    final values = [for (var i = 0; i < 1000; i++) math.sin(i / 20)];
    final picked = downsampleLttb(values, 100);

    expect(picked, hasLength(100));
    expect(picked.first, 0);
    expect(picked.last, 999);
    expect(picked, orderedEquals([...picked]..sort()));
  });

  test('keeps a lone spike that plain striding would drop', () {
    final values = List<double>.filled(1000, 1)..[503] = 50;

    expect(downsampleLttb(values, 50), contains(503));
  });

  test('handles degenerate targets', () {
    expect(downsampleLttb(const <double>[], 5), isEmpty);
    expect(downsampleLttb([1, 2, 3, 4], 2), [0, 3]);
    expect(downsampleLttb([1, 2, 3, 4], 0), [0, 3]);
  });
}
