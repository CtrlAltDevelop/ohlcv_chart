/// Picks [target] indices of [values] that keep its visual shape.
///
/// Largest-triangle-three-buckets: the first and last points always stay, and
/// from each bucket in between the point forming the largest triangle with its
/// neighbours is kept, so peaks and troughs survive where plain striding would
/// lose them. Use it to draw a long line in a few hundred points.
///
/// Returns every index when [values] already has no more than [target] points
/// (and always at least the first and last for a [target] under two).
List<int> downsampleLttb(List<double> values, int target) {
  final count = values.length;
  if (count == 0) return const [];
  if (count <= 2 || target >= count) {
    return List<int>.generate(count, (i) => i);
  }
  if (target < 3) return [0, count - 1];

  final picked = <int>[0];
  final bucketSize = (count - 2) / (target - 2);
  var anchor = 0;
  for (var bucket = 0; bucket < target - 2; bucket++) {
    final start = (bucket * bucketSize).floor() + 1;
    final end = ((bucket + 1) * bucketSize).floor() + 1;
    final nextStart = end;
    final nextEnd = (((bucket + 2) * bucketSize).floor() + 1).clamp(
      nextStart + 1,
      count,
    );

    var avgX = 0.0;
    var avgY = 0.0;
    for (var i = nextStart; i < nextEnd; i++) {
      avgX += i;
      avgY += values[i];
    }
    avgX /= nextEnd - nextStart;
    avgY /= nextEnd - nextStart;

    var best = start;
    var bestArea = -1.0;
    for (var i = start; i < end; i++) {
      final area =
          ((anchor - avgX) * (values[i] - values[anchor]) -
                  (anchor - i) * (avgY - values[anchor]))
              .abs();
      if (area > bestArea) {
        bestArea = area;
        best = i;
      }
    }
    picked.add(best);
    anchor = best;
  }
  picked.add(count - 1);
  return picked;
}
