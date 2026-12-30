import 'trading.dart';

/// When a [TradingSession] next opens or closes, for a countdown or a
/// "market closed, opens Monday 09:30" label.
extension TradingSessionSchedule on TradingSession {
  /// The first open strictly after [time], in [time]'s own zone (UTC or local),
  /// or null when [weekdays] is empty.
  DateTime? nextOpen(DateTime time) => _next(time, open, 0);

  /// The first close strictly after [time], in [time]'s own zone, or null when
  /// [weekdays] is empty. Inside a session this is when it ends.
  DateTime? nextClose(DateTime time) => _next(time, close, isOvernight ? 1 : 0);

  DateTime? _next(DateTime time, Duration clock, int daysLater) {
    // From yesterday, whose overnight session may still be running.
    for (var offset = -1; offset <= 8; offset++) {
      final day = DateTime.utc(time.year, time.month, time.day + offset);
      if (!weekdays.contains(day.weekday)) continue;
      final at = time.isUtc
          ? DateTime.utc(
              day.year,
              day.month,
              day.day + daysLater,
              0,
              0,
              0,
              0,
              clock.inMicroseconds,
            )
          : DateTime(
              day.year,
              day.month,
              day.day + daysLater,
              0,
              0,
              0,
              0,
              clock.inMicroseconds,
            );
      if (at.isAfter(time)) return at;
    }
    return null;
  }
}
