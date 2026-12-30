import '../entity/k_line_entity.dart';

/// What is wrong with a candle, as reported by [findCandleIssues].
enum CandleIssueType {
  /// The candle has no timestamp.
  missingTime,

  /// Its time is the same as an earlier candle's.
  duplicateTime,

  /// Its time is before the candle listed ahead of it.
  outOfOrder,

  /// A price or the volume is NaN or infinite.
  nonFinite,

  /// The high is below the low.
  highBelowLow,

  /// The open or the close is outside the low-to-high range.
  outsideRange,

  /// The volume is below zero.
  negativeVolume,
}

/// One problem found in a candle list: which candle, and what is wrong.
class CandleIssue {
  /// Creates an issue about the candle at [index].
  const CandleIssue(this.index, this.type);

  /// Index into the list that was checked.
  final int index;

  /// What is wrong.
  final CandleIssueType type;

  @override
  bool operator ==(Object other) =>
      other is CandleIssue && other.index == index && other.type == type;

  @override
  int get hashCode => Object.hash(index, type);

  @override
  String toString() => 'CandleIssue($index, ${type.name})';
}

/// Checks [candles] for the faults that make a chart draw wrongly, such as bad
/// feed data. An empty result means the list is clean.
///
/// ```dart
/// assert(findCandleIssues(candles).isEmpty);
/// ```
List<CandleIssue> findCandleIssues(List<KLineEntity> candles) {
  final issues = <CandleIssue>[];
  final seen = <int>{};
  DateTime? previous;
  for (var i = 0; i < candles.length; i++) {
    final c = candles[i];
    void report(CandleIssueType type) => issues.add(CandleIssue(i, type));

    final time = c.dateTime;
    if (time == null) {
      report(CandleIssueType.missingTime);
    } else {
      if (!seen.add(time.microsecondsSinceEpoch)) {
        report(CandleIssueType.duplicateTime);
      } else if (previous != null && time.isBefore(previous)) {
        report(CandleIssueType.outOfOrder);
      }
      previous = time;
    }

    if (![c.open, c.high, c.low, c.close, c.vol].every((v) => v.isFinite)) {
      report(CandleIssueType.nonFinite);
      continue;
    }
    if (c.high < c.low) {
      report(CandleIssueType.highBelowLow);
    } else if (c.open > c.high ||
        c.open < c.low ||
        c.close > c.high ||
        c.close < c.low) {
      report(CandleIssueType.outsideRange);
    }
    if (c.vol < 0) report(CandleIssueType.negativeVolume);
  }
  return issues;
}
