import 'dart:convert';

import '../entity/drawing_codec.dart';

/// Named sets of drawings, such as one per symbol and timeframe.
///
/// Save the chart's drawings under a key like `BTC/1h` and load them back when
/// the user returns to it. [save] stores a copy, so later edits to the drawings
/// on screen do not leak into the saved layout.
///
/// ```dart
/// final layouts = DrawingLayouts.decode(prefs.getString('layouts') ?? '');
/// layouts.save('BTC/1h', controller.drawings);
/// await prefs.setString('layouts', layouts.encode());
/// ```
class DrawingLayouts {
  /// Creates an empty collection.
  DrawingLayouts();

  /// Restores layouts written by [encode]; anything unreadable gives an empty set.
  factory DrawingLayouts.decode(String source) {
    final layouts = DrawingLayouts();
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map<String, dynamic>) return layouts;
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is Map<String, dynamic>) {
          layouts._layouts[entry.key] = ChartDrawings.fromJson(value);
        }
      }
    } on FormatException {
      // A corrupt save is treated as no save.
    }
    return layouts;
  }

  final Map<String, ChartDrawings> _layouts = {};

  /// The keys layouts are saved under, in the order they were first saved.
  List<String> get keys => List.unmodifiable(_layouts.keys);

  /// Stores a copy of [drawings] under [key], replacing any earlier layout.
  void save(String key, ChartDrawings drawings) {
    _layouts[key] = ChartDrawings.fromJson(drawings.toJson());
  }

  /// A copy of the layout saved under [key], or null if there is none.
  ChartDrawings? load(String key) {
    final saved = _layouts[key];
    return saved == null ? null : ChartDrawings.fromJson(saved.toJson());
  }

  /// Deletes the layout under [key]; whether there was one.
  bool remove(String key) => _layouts.remove(key) != null;

  /// Writes every layout as one JSON string.
  String encode() => jsonEncode({
    for (final entry in _layouts.entries) entry.key: entry.value.toJson(),
  });
}
