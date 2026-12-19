import 'terrain.dart';
import 'town.dart';

enum Landmark {
  shop,
  market,
  farmhouse,
  windmill,
  watermill,
  lighthouse,
  boathouse,
  warehouse,
  clock,
  bell,
  castle,
  church,
  watchtower,
  aqueduct;

  bool get customRoof => switch (this) {
    shop || market || farmhouse || watermill || warehouse || boathouse => false,
    _ => true,
  };

  // Do not light windows behind a clock, lantern or covered frontage.
  bool covered(int k, int height) => switch (this) {
    boathouse || market || warehouse => k == 0,
    lighthouse || windmill || watermill || farmhouse => k > 0,
    church => height == 4 && k == height - 1,
    watchtower || clock => k == height - 1,
    _ => false,
  };

  bool get masonry => switch (this) {
    castle || church || aqueduct || clock || bell => true,
    _ => false,
  };
}

/// A span is decoration over open water. Only the two banks are editable.
Set<int> aqueducts(Town town) {
  final t = town.terrain, w = t.width;
  final spans = <int>{};
  for (final e in town.storeys.entries) {
    if (e.value != 3 || t.ground[e.key].water) continue;
    final x = e.key % w, y = e.key ~/ w;
    var bank = x + 1;
    while (bank <= x + 3 &&
        t.inside(bank, y) &&
        t.at(bank, y).water &&
        town.heightAt(bank, y) == 0) {
      bank++;
    }
    if (bank > x + 1 && town.heightAt(bank, y) == 3 && !t.at(bank, y).water) {
      for (var u = x; u <= bank; u++) {
        spans.add(t.index(u, y));
      }
    }
  }
  return spans;
}

Map<int, Landmark> landmarks(
  Town town, {
  required Set<int> spans,
  required Set<int> shopfronts,
  required Set<int> courts,
  required Set<int> docks,
}) {
  final t = town.terrain, w = t.width;
  final result = {for (final i in spans) i: Landmark.aqueduct};
  bool land(int x, int y) =>
      town.heightAt(x, y) > 0 && t.at(x, y) != Ground.shallows;

  // Read each unbroken row of land buildings once, west to east.
  for (final i in town.storeys.keys) {
    final x = i % w, y = i ~/ w;
    if (!land(x, y) || land(x - 1, y)) continue;
    final heights = <int>[];
    while (land(x + heights.length, y)) {
      heights.add(town.storeys[i + heights.length]!);
    }
    final kind = switch (heights) {
      [2, 4, 2] => Landmark.church,
      [>= 5, 3, >= 5] || [>= 5, 3, 3, >= 5] => Landmark.castle,
      _ => null,
    };
    if (kind != null) {
      for (var j = 0; j < heights.length; j++) {
        result[i + j] = kind;
      }
      continue;
    }
    // Low equal-height frontages can share a hall or a storehouse.
    for (var start = 0; start < heights.length;) {
      final h = heights[start];
      var end = start + 1;
      while (end < heights.length && heights[end] == h) {
        end++;
      }
      if (end - start >= 2 && h <= 2) {
        var dock = false, court = false;
        for (var j = start; j < end; j++) {
          dock |= docks.contains(i + j);
          court |= courts.contains(i + j + w);
        }
        if (court || dock) {
          for (var j = start; j < end; j++) {
            result[i + j] = court ? Landmark.market : Landmark.warehouse;
          }
        }
      }
      start = end;
    }
  }

  for (final e in town.storeys.entries) {
    final i = e.key, x = i % w, y = i ~/ w, h = e.value;
    if (result.containsKey(i)) continue;
    if (h <= 2 && t.ground[i] == Ground.shallows) {
      result[i] = Landmark.boathouse;
      continue;
    }
    if (h <= 2 && shopfronts.contains(i)) {
      result[i] = Landmark.shop;
      continue;
    }
    if (h == 1) continue;

    var peak = true, sea = false, meadow = true, nearby = 0;
    for (var v = y - 2; v <= y + 2; v++) {
      for (var u = x - 2; u <= x + 2; u++) {
        final other = town.heightAt(u, v);
        if (other > 0 && (u != x || v != y)) nearby++;
        if ((u - x).abs() > 1 || (v - y).abs() > 1) continue;
        if (!t.inside(u, v)) {
          meadow = false;
          continue;
        }
        final g = t.at(u, v);
        if (g == Ground.shallows || g == Ground.deep) sea = true;
        if (g != Ground.meadow) meadow = false;
        if ((u != x || v != y) && other >= h) peak = false;
      }
    }
    if (!peak) continue;
    if (sea && h >= 4) {
      result[i] = Landmark.lighthouse;
    } else if (h >= 5) {
      result[i] = nearby >= 3 ? Landmark.clock : Landmark.bell;
    } else if (nearby == 0 && h == 4) {
      result[i] = Landmark.watchtower;
    } else if (nearby == 0 && meadow) {
      result[i] = h == 3 ? Landmark.windmill : Landmark.farmhouse;
    }
  }
  return result;
}
