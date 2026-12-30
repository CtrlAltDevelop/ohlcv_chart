import 'dart:math' as math;

import '../entity/k_line_entity.dart';
import 'axis_ticks.dart' show timeBucket;

/// Joins [updates] into [candles] by time: the usual step after paging in older
/// history or re-fetching the newest candles.
///
/// Returns a new list, oldest first, with one candle per instant. Where both
/// lists (or one list twice) have the same time, the later one wins, so
/// [updates] replaces what it overlaps. Candles with no time cannot be placed
/// and are left out. Neither input is changed.
List<KLineEntity> mergeCandles(
  List<KLineEntity> candles,
  List<KLineEntity> updates,
) {
  final byTime = <int, KLineEntity>{};
  for (final list in [candles, updates]) {
    for (final candle in list) {
      final time = candle.dateTime;
      if (time != null) byTime[time.microsecondsSinceEpoch] = candle;
    }
  }
  return [for (final key in byTime.keys.toList()..sort()) byTime[key]!];
}

/// Folds one trade into [candles], for a feed that sends ticks, not candles.
///
/// Returns a new list: the newest candle is replaced when [time] falls in its
/// [timeframe] bucket, and a new candle is appended, stamped with the bucket's
/// opening time, when it falls after it. [volume] is added to the candle's.
/// The bucket is read on the newest candle's clock (UTC or local), so [time]
/// may be on either.
///
/// A trade older than the newest candle's bucket is ignored (re-fetch and
/// [mergeCandles] to apply corrections), as is one with a price or volume that
/// is not finite, and any trade when [timeframe] is shorter than a second. In
/// those cases [candles] itself is returned.
List<KLineEntity> applyTrade(
  List<KLineEntity> candles, {
  required DateTime time,
  required double price,
  required Duration timeframe,
  double volume = 0,
}) {
  if (timeframe < const Duration(seconds: 1) ||
      !price.isFinite ||
      !volume.isFinite) {
    return candles;
  }
  final last = candles.isEmpty ? null : candles.last;
  final lastTime = last?.dateTime;
  if (lastTime != null) {
    time = lastTime.isUtc ? time.toUtc() : time.toLocal();
  }
  if (last != null && lastTime != null) {
    final bucket = timeBucket(time, timeframe);
    final lastBucket = timeBucket(lastTime, timeframe);
    if (bucket < lastBucket) return candles;
    if (bucket == lastBucket) {
      return [
        ...candles.take(candles.length - 1),
        KLineEntity.fromCustom(
          open: last.open,
          high: math.max(last.high, price),
          low: math.min(last.low, price),
          close: price,
          vol: last.vol + volume,
          dateTime: lastTime,
          amount: last.amount == null ? null : last.amount! + price * volume,
        ),
      ];
    }
  }
  return [
    ...candles,
    KLineEntity.fromCustom(
      open: price,
      high: price,
      low: price,
      close: price,
      vol: volume,
      dateTime: _bucketStart(time, timeframe),
    ),
  ];
}

/// When the bucket [timeBucket] puts [time] in opened, on the same clock.
DateTime _bucketStart(DateTime time, Duration step) {
  DateTime at(int year, [int month = 1, int day = 1, int micros = 0]) =>
      time.isUtc
      ? DateTime.utc(year, month, day, 0, 0, 0, 0, micros)
      : DateTime(year, month, day, 0, 0, 0, 0, micros);
  // The calendar steps, matching how `timeBucket` numbers them.
  if (step >= const Duration(days: 28)) {
    if (step >= const Duration(days: 365)) return at(time.year);
    final months = step.inDays >= 180
        ? 6
        : step.inDays >= 90
        ? 3
        : 1;
    return at(time.year, (time.month - 1) ~/ months * months + 1);
  }
  final wall = DateTime.utc(
    time.year,
    time.month,
    time.day,
    time.hour,
    time.minute,
    time.second,
  ).millisecondsSinceEpoch;
  const week = Duration.millisecondsPerDay * 7;
  final shift = step.inMilliseconds % week == 0
      ? Duration.millisecondsPerDay * 4
      : 0;
  final opened = DateTime.fromMillisecondsSinceEpoch(
    ((wall - shift) / step.inMilliseconds).floor() * step.inMilliseconds +
        shift,
    isUtc: true,
  );
  return at(
    opened.year,
    opened.month,
    opened.day,
    opened
        .difference(DateTime.utc(opened.year, opened.month, opened.day))
        .inMicroseconds,
  );
}

/// Fills the holes in [candles] with flat, zero-volume candles every [interval],
/// each priced at the close before it.
///
/// Returns a new list. [candles] must be oldest first. Pass [where] to keep the
/// fill inside trading hours, such as `where: session.contains`, so nights and
/// weekends stay closed. At most [maxPerGap] intervals of a single hole are
/// looked at, counting those [where] rejects.
///
/// A slot within half an [interval] of the next candle is left alone, so a
/// daylight saving change does not put an extra bar between two local days.
List<KLineEntity> fillCandleGaps(
  List<KLineEntity> candles,
  Duration interval, {
  bool Function(DateTime time)? where,
  int maxPerGap = 10000,
}) {
  if (interval <= Duration.zero) return [...candles];
  final out = <KLineEntity>[];
  for (final candle in candles) {
    final previous = out.isEmpty ? null : out.last;
    final from = previous?.dateTime;
    final to = candle.dateTime;
    if (previous != null && from != null && to != null) {
      final price = previous.close;
      var time = from.add(interval);
      for (
        var n = 0;
        n < maxPerGap && to.difference(time) > interval ~/ 2;
        n++
      ) {
        if (where == null || where(time)) {
          out.add(
            KLineEntity.fromCustom(
              open: price,
              high: price,
              low: price,
              close: price,
              vol: 0,
              dateTime: time,
            ),
          );
        }
        time = time.add(interval);
      }
    }
    out.add(candle);
  }
  return out;
}
