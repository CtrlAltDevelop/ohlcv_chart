import 'package:flutter/foundation.dart';

import 'entity/horizontal_line.dart';
import 'entity/k_line_entity.dart';
import 'entity/line.dart';

/// One price alert that fired: which level, when, and where price was.
class AlertLogEntry {
  /// Creates an entry.
  const AlertLogEntry({
    required this.price,
    required this.close,
    this.title,
    this.time,
  });

  /// Restores an entry written by [toJson].
  factory AlertLogEntry.fromJson(Map<String, dynamic> json) => AlertLogEntry(
    price: (json['price'] as num).toDouble(),
    close: (json['close'] as num).toDouble(),
    title: json['title'] as String?,
    time: DateTime.tryParse('${json['time']}'),
  );

  /// The level that was crossed.
  final double price;

  /// The close of the candle that crossed it.
  final double close;

  /// The level's title, when it has one.
  final String? title;

  /// The open time of the candle that crossed it.
  final DateTime? time;

  /// Writes the entry as JSON.
  Map<String, dynamic> toJson() => {
    'price': price,
    'close': close,
    'title': ?title,
    'time': ?time?.toIso8601String(),
  };
}

/// A running history of the alerts a chart has fired, newest first.
///
/// Hand [record] to the chart as its alert callback and show [entries] in a
/// list; the log notifies listeners on every change.
///
/// ```dart
/// final log = AlertLog();
/// KChartWidget(onDrawingAlert: log.record, /* … */);
/// ```
class AlertLog extends ChangeNotifier {
  /// Creates an empty log that keeps at most [capacity] entries.
  AlertLog({this.capacity = 100});

  /// Restores a log written by [toJson].
  factory AlertLog.fromJson(Map<String, dynamic> json, {int capacity = 100}) {
    final log = AlertLog(capacity: capacity);
    final saved = json['entries'];
    if (saved is List) {
      log._entries.addAll(
        [
          for (final entry in saved)
            // A damaged entry is dropped rather than losing the whole log.
            if (entry is Map<String, dynamic> &&
                entry['price'] is num &&
                entry['close'] is num &&
                entry['title'] is String?)
              AlertLogEntry.fromJson(entry),
        ].take(capacity),
      );
    }
    return log;
  }

  /// How many entries are kept; the oldest fall off.
  final int capacity;

  final List<AlertLogEntry> _entries = [];

  /// The alerts that fired, newest first.
  List<AlertLogEntry> get entries => List.unmodifiable(_entries);

  /// Adds the crossing of [drawing] by [candle]; matches `onDrawingAlert`.
  ///
  /// [level] is the price that was crossed. Left out, the drawing's level
  /// nearest the close is logged.
  void record(ChartLine drawing, KLineEntity candle, [double? level]) {
    final time = candle.dateTime;
    final entry = AlertLogEntry(
      price: level ?? _levelOf(drawing, candle),
      close: candle.close,
      title: drawing is HorizontalLine ? drawing.title : null,
      time: time,
    );
    _entries.insert(0, entry);
    if (_entries.length > capacity) _entries.removeLast();
    notifyListeners();
  }

  /// Empties the log.
  void clear() {
    _entries.clear();
    notifyListeners();
  }

  /// Writes the log as JSON, newest first.
  Map<String, dynamic> toJson() => {
    'entries': [for (final entry in _entries) entry.toJson()],
  };

  /// The level of [drawing] nearest the candle's close.
  static double _levelOf(ChartLine drawing, KLineEntity candle) {
    if (drawing is HorizontalLine) return drawing.price;
    final time = candle.dateTime;
    if (drawing is! AlertingDrawing || time == null) return candle.close;
    final levels = drawing.alertLevelsAt(time);
    if (levels.isEmpty) return candle.close;
    return levels.reduce(
      (a, b) => (a - candle.close).abs() <= (b - candle.close).abs() ? a : b,
    );
  }
}
