import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ohlcv_chart/ohlcv_chart.dart';
import 'package:ohlcv_chart/src/utils/number_util.dart';

KLineEntity bar(
  DateTime time, {
  double open = 10,
  double high = 12,
  double low = 8,
  double close = 11,
  double vol = 100,
}) => KLineEntity.fromCustom(
  open: open,
  high: high,
  low: low,
  close: close,
  vol: vol,
  dateTime: time,
);

DateTime day(int d, [int h = 0, int m = 0]) => DateTime.utc(2026, 1, d, h, m);

List<KLineEntity> wave(int n) => [
  for (var i = 0; i < n; i++)
    bar(
      day(1).add(Duration(hours: i)),
      open: 100 + (i % 7),
      high: 103 + (i % 11),
      low: 97 - (i % 5),
      close: 100 + (i * 3 % 13),
      vol: 10.0 + (i % 9),
    ),
];

void main() {
  group('mergeCandles', () {
    test('sorts, dedupes and lets updates win', () {
      final old = [bar(day(2)), bar(day(3), close: 9)];
      final merged = mergeCandles(old, [bar(day(3), close: 12), bar(day(1))]);
      expect(merged.map((c) => c.dateTime), [day(1), day(2), day(3)]);
      expect(merged.last.close, 12);
      expect(old.last.close, 9);
    });
  });

  group('applyTrade', () {
    const minute = Duration(minutes: 1);

    test('opens a candle on the bucket boundary', () {
      final out = applyTrade(
        const [],
        time: DateTime.utc(2026, 1, 1, 9, 30, 42),
        price: 5,
        volume: 2,
        timeframe: minute,
      );
      expect(out.single.dateTime, day(1, 9, 30));
      expect(out.single.open, 5);
      expect(out.single.vol, 2);
    });

    test('updates the newest candle, then appends the next', () {
      final start = [bar(day(1, 9))];
      final same = applyTrade(
        start,
        time: day(1, 9).add(const Duration(seconds: 5)),
        price: 20,
        volume: 1,
        timeframe: minute,
      );
      expect(same.single.high, 20);
      expect(same.single.close, 20);
      expect(same.single.vol, 101);
      expect(start.single.high, 12);
      final next = applyTrade(
        same,
        time: day(1, 9, 1),
        price: 21,
        timeframe: minute,
      );
      expect(next.length, 2);
    });

    test('buckets a local trade on the UTC candles\' clock', () {
      final out = applyTrade(
        [bar(day(1, 9))],
        time: day(1, 9).add(const Duration(seconds: 5)).toLocal(),
        price: 11,
        timeframe: minute,
      );
      expect(out.length, 1);
      final start = [bar(day(1))];
      expect(
        applyTrade(
          start,
          time: day(2),
          price: 1,
          timeframe: const Duration(microseconds: 1),
        ),
        same(start),
      );
    });

    test('ignores late and broken trades', () {
      final start = [bar(day(2))];
      for (final price in [double.nan, 5.0]) {
        final out = applyTrade(
          start,
          time: day(1),
          price: price,
          timeframe: minute,
        );
        expect(identical(out, start), isTrue);
      }
    });

    test('weekly and monthly candles open on Monday and the first', () {
      DateTime opened(Duration timeframe) => applyTrade(
        const [],
        time: DateTime.utc(2026, 1, 15, 13),
        price: 1,
        timeframe: timeframe,
      ).single.dateTime!;
      expect(opened(const Duration(days: 7)), day(12));
      expect(opened(const Duration(days: 30)), day(1));
      expect(opened(const Duration(hours: 4)), day(15, 12));
    });
  });

  group('fillCandleGaps', () {
    test('adds flat candles at the previous close', () {
      final out = fillCandleGaps([
        bar(day(1)),
        bar(day(4)),
      ], const Duration(days: 1));
      expect(out.map((c) => c.dateTime), [day(1), day(2), day(3), day(4)]);
      expect(out[1].open, 11);
      expect(out[1].vol, 0);
    });

    test('a 25 hour day gets no extra bar', () {
      final out = fillCandleGaps([
        bar(day(1)),
        bar(day(2, 1)),
      ], const Duration(days: 1));
      expect(out.length, 2);
    });

    test('honours where and maxPerGap', () {
      final filtered = fillCandleGaps(
        [bar(day(1)), bar(day(5))],
        const Duration(days: 1),
        where: (time) => time.day != 3,
      );
      expect(filtered.map((c) => c.dateTime!.day), [1, 2, 4, 5]);
      expect(
        fillCandleGaps(
          [bar(day(1)), bar(day(5))],
          const Duration(days: 1),
          maxPerGap: 1,
        ).length,
        3,
      );
    });
  });

  test('findCandleIssues names each fault', () {
    final issues = findCandleIssues([
      bar(day(2)),
      bar(day(2)),
      bar(day(1), high: 5, low: 8),
      bar(day(3), close: 20),
      bar(day(4), vol: -1),
      bar(day(5), open: double.nan),
    ]);
    expect(issues, const [
      CandleIssue(1, CandleIssueType.duplicateTime),
      CandleIssue(2, CandleIssueType.outOfOrder),
      CandleIssue(2, CandleIssueType.highBelowLow),
      CandleIssue(3, CandleIssueType.outsideRange),
      CandleIssue(4, CandleIssueType.negativeVolume),
      CandleIssue(5, CandleIssueType.nonFinite),
    ]);
    expect(findCandleIssues(wave(1)), isEmpty);
  });

  test('CandleStats sums a window', () {
    expect(CandleStats.of(const []), isNull);
    final stats = CandleStats.of([
      bar(day(1), close: 20, high: 20),
      bar(day(2), close: 15, high: 15, low: 2),
    ])!;
    expect(stats.high, 20);
    expect(stats.low, 2);
    expect(stats.volume, 200);
    expect(stats.change, 5);
    expect(stats.changePercent, 50);
    expect(stats.maxDrawdown, 0.25);
    expect(stats.vwap, closeTo((16 + 32 / 3) / 2, 1e-9));
  });

  test('findCrossovers reports side changes, not touches or gaps', () {
    final zero = List<double?>.filled(8, 0);
    expect(findCrossovers([-0.0, 1], [0.0, 0.0]), isEmpty);
    expect(findCrossovers([-1, 0, -1, 1, 0, -2, null, 3], zero), const [
      Crossover(3, rising: true),
      Crossover(5, rising: false),
    ]);
  });

  test('findDivergences finds a lower low with a higher oscillator', () {
    final lows = [9.0, 8, 5, 8, 9, 8, 4, 8, 9];
    final candles = [
      for (var i = 0; i < lows.length; i++)
        bar(day(i + 1), low: lows[i].toDouble(), high: 12),
    ];
    final found = findDivergences(candles, [
      50,
      40,
      20,
      40,
      50,
      40,
      30,
      40,
      50,
    ], strength: 2);
    expect(found, const [Divergence(2, 6, bullish: true)]);
    expect(findDivergences(candles, const [], strength: 2), isEmpty);
  });

  group('new indicators', () {
    test('relative volume is volume over the earlier average', () {
      final candles = [
        bar(day(1), vol: 10),
        bar(day(2), vol: 30),
        bar(day(3), vol: 40),
      ];
      expect(relativeVolumeSeries(candles, 2), [null, null, 2]);
    });

    test('historical volatility of a steady rise is zero', () {
      final candles = [
        for (var i = 0; i < 6; i++) bar(day(i + 1), close: 100.0 * (1 << i)),
      ];
      expect(historicalVolatilitySeries(candles, 3).last, closeTo(0, 1e-9));
    });

    test('historical volatility of a swing is annualised', () {
      final candles = [
        bar(day(1), close: 100),
        bar(day(2), close: 110),
        bar(day(3), close: 100),
      ];
      // Returns of +r and -r: a sample variance of 2r^2.
      expect(
        historicalVolatilitySeries(candles, 2).last,
        closeTo(math.log(1.1) * math.sqrt(2 * 252) * 100, 1e-9),
      );
    });

    test('ultimate oscillator is the share of the range bought', () {
      // Each candle: 3 of buying pressure in a true range of 4.
      final candles = [for (var i = 0; i < 30; i++) bar(day(i + 1))];
      expect(ultimateOscillatorSeries(candles).last, closeTo(75, 1e-9));
    });

    test('ultimate oscillator stays within 0 and 100', () {
      final values = ultimateOscillatorSeries(wave(60)).whereType<double>();
      expect(values.length, 32);
      expect(values.every((v) => v >= 0 && v <= 100), isTrue);
    });

    test('catalog round-trips them', () {
      for (final indicator in [
        RelativeVolumeIndicator(period: 9),
        HistoricalVolatilityIndicator(periodsPerYear: 365),
        UltimateOscillatorIndicator(long: 30),
      ]) {
        expect(indicatorFromJson(indicatorToJson(indicator)!), indicator);
      }
    });

    test('extending matches a full computation', () {
      final candles = wave(300);
      for (final indicator in <Indicator>[
        RelativeVolumeIndicator(),
        HistoricalVolatilityIndicator(),
        UltimateOscillatorIndicator(),
        HmaIndicator(),
        CmfIndicator(),
        VortexIndicator(),
        ChoppinessIndicator(),
      ]) {
        final full = indicator.compute(candles).lines;
        // An appended candle, several at once, a tick, and inside the warm-up.
        for (final (length, from) in [
          (299, 298),
          (250, 250),
          (300, 299),
          (9, 9),
        ]) {
          final before = indicator.compute(candles.sublist(0, length));
          expect(
            indicator.extendSeries(candles, before, from)!.lines,
            full,
            reason: '${indicator.label} from $from',
          );
        }
      }
    });
  });

  group('TradingSessionSchedule', () {
    const day9to16 = TradingSession(
      open: Duration(hours: 9, minutes: 30),
      close: Duration(hours: 16),
    );

    test('skips the weekend', () {
      // 2 January 2026 is a Friday.
      expect(day9to16.nextOpen(day(2, 12)), day(5, 9, 30));
      expect(day9to16.nextClose(day(2, 12)), day(2, 16));
    });

    test('closes an overnight session the next morning', () {
      const overnight = TradingSession(
        open: Duration(hours: 18),
        close: Duration(hours: 2),
      );
      expect(overnight.nextClose(day(3, 1)), day(3, 2));
      expect(overnight.nextOpen(day(3, 1)), day(5, 18));
    });

    test('is null with no trading days', () {
      const never = TradingSession(
        open: Duration.zero,
        close: Duration(hours: 1),
        weekdays: {},
      );
      expect(never.nextOpen(day(1)), isNull);
    });
  });

  group('regressions', () {
    test('a negative fraction keeps its sign', () {
      expect(NumberUtil.format(-0.5), '-0.50');
      expect(NumberUtil.formatFixed(-0.5, 2), '-0.50');
      // The web keeps the sign of a value truncated to zero.
      expect(NumberUtil.formatFixed(-0.001, 2), kIsWeb ? '-0.00' : '0.00');
    });

    test('a candle keeps its time through toJson', () {
      final saved = bar(day(3, 4)).toJson();
      expect(KLineEntity.fromJson(saved).dateTime, day(3, 4));
    });

    test('a yyyyMMdd CSV date is not read as milliseconds', () {
      final read = candlesFromCsv('date,open,high,low,close\n20260131,1,1,1,1');
      expect(read.single.dateTime, DateTime(2026, 1, 31));
    });

    test('one damaged alert entry does not lose the log', () {
      final log = AlertLog.fromJson({
        'entries': [
          {'price': 'x', 'close': 1},
          {'price': 2, 'close': 3},
        ],
      });
      expect(log.entries.single.price, 2);
    });

    test('comparisonAnchor with no candles is null', () {
      final resolved = ResolvedComparison(
        series: ComparisonSeries(label: 'a', points: const []),
        values: const [],
      );
      expect(comparisonAnchor(resolved, const [], 0, 0), isNull);
    });
  });
}
