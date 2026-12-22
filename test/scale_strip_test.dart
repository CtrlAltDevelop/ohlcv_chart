import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ohlcv_chart/ohlcv_chart.dart';

import 'test_utils.dart';

void main() {
  testWidgets('only a horizontal drag on the bottom strip zooms', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final controller = KChartController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 600,
            height: 400,
            child: KChartWidget(
              candles(rampThenFall(200)),
              ChartColors(),
              controller: controller,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final box = tester.getRect(find.byType(KChartWidget));
    final strip = Offset(box.center.dx, box.bottom - 10);

    await tester.dragFrom(strip, const Offset(0, -80));
    await tester.pump();
    expect(controller.scale, 1.0);

    await tester.dragFrom(strip, const Offset(-80, 0));
    await tester.pump();
    expect(controller.scale, greaterThan(1.0));
    debugDefaultTargetPlatformOverride = null;
  });
}
