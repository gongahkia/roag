import 'dart:ui';

// query results retain insertion order, including coincident entities.
class SpatialGrid<T> {
  static const span = 96.0;
  final Map<(int, int), List<(int, Offset, T)>> _buckets = {};
  int length = 0, examined = 0;
  void clear() {
    _buckets.clear();
    length = 0;
  }

  void add(T value, Offset position) {
    final key = ((position.dx / span).floor(), (position.dy / span).floor());
    (_buckets[key] ??= []).add((length++, position, value));
  }

  Iterable<T> query(Rect area) {
    final found = <(int, Offset, T)>[];
    for (
      var y = (area.top / span).floor();
      y <= (area.bottom / span).floor();
      y++
    ) {
      for (
        var x = (area.left / span).floor();
        x <= (area.right / span).floor();
        x++
      ) {
        for (final entry in _buckets[(x, y)] ?? <(int, Offset, T)>[]) {
          examined++;
          if (area.contains(entry.$2)) found.add(entry);
        }
      }
    }
    found.sort((a, b) => a.$1.compareTo(b.$1));
    return found.map((e) => e.$3);
  }
}
