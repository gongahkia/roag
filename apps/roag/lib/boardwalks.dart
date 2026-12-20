import 'dart:typed_data';

import 'terrain.dart';
import 'town.dart';

/// how far a boardwalk runs over still water, in cells.
const boardwalkReach = 8;

/// which still-water cells a boardwalk can reach: open water within
/// [boardwalkReach] cells of dry ground, or of a building already reached.
/// Buildings in water beyond that are islands, with only a jetty.
Uint8List waterReach(Town town) {
  final t = town.terrain, w = t.width, n = t.ground.length;
  final dist = Uint8List(n)..fillRange(0, n, 255);
  final queue = <int>[];
  for (var i = 0; i < n; i++) {
    final g = t.ground[i];
    if (g.water || g == Ground.rock) continue;
    dist[i] = 0;
    queue.add(i);
  }
  for (var q = 0; q < queue.length; q++) {
    final i = queue[q], d = dist[i], x = i % w, y = i ~/ w;
    for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final u = x + dx, v = y + dy;
      if (!t.inside(u, v)) continue;
      final j = t.index(u, v);
      if (!t.ground[j].afloat) continue;
      // a building that a boardwalk reaches counts as land again.
      final nd = town.storeys.containsKey(j) ? 0 : d + 1;
      if (nd > boardwalkReach || nd >= dist[j]) continue;
      dist[j] = nd;
      queue.add(j);
    }
  }
  final out = Uint8List(n);
  for (var i = 0; i < n; i++) {
    if (t.ground[i].afloat && dist[i] <= boardwalkReach) out[i] = 1;
  }
  return out;
}
