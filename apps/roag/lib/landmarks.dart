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
  aqueduct,
  bakery([1, 2, 1]),
  blacksmith([1, 3, 1]),
  inn([2, 3, 2]),
  library([3, 2, 3]),
  schoolhouse([2, 1, 2]),
  theatre([2, 3, 3, 2]),
  courthouse([3, 4, 3]),
  guildHall([4, 3, 4]),
  teaHouse([1, 2, 3]),
  pottery([3, 1, 1, 3]),
  museum([2, 3, 4, 3, 2]),
  greenhouse([1, 2, 2, 1], Landscape.temperate),
  townHall([2, 4, 4, 2], Landscape.temperate),
  vineyard([1, 1, 2], Landscape.temperate),
  waterGarden([2, 1, 1, 2], Landscape.temperate),
  clockworkWorkshop([1, 4, 1], Landscape.temperate),
  bathhouse([1, 2, 2, 1], Landscape.tundra),
  mountainLodge([2, 4, 4, 2], Landscape.tundra),
  icehouse([1, 1, 2], Landscape.tundra),
  timberLonghouse([2, 1, 1, 2], Landscape.tundra),
  hearthHall([1, 4, 1], Landscape.tundra),
  oasisPavilion([1, 2, 2, 1], Landscape.desert),
  domedPalace([2, 4, 4, 2], Landscape.desert),
  windcatcher([1, 1, 2], Landscape.desert),
  caravanserai([2, 1, 1, 2], Landscape.desert),
  minaret([1, 4, 1], Landscape.desert),
  mushroomLibrary([1, 2, 2, 1], Landscape.mushroomForest),
  lanternTree([2, 4, 4, 2], Landscape.mushroomForest),
  hollowStumpInn([1, 1, 2], Landscape.mushroomForest),
  glowcapNursery([2, 1, 1, 2], Landscape.mushroomForest),
  sporeTower([1, 4, 1], Landscape.mushroomForest),
  crystalObservatory([1, 2, 2, 1], Landscape.crystalHighlands),
  crystalCathedral([2, 4, 4, 2], Landscape.crystalHighlands),
  floatingShrine([1, 1, 2], Landscape.crystalHighlands),
  geodeHall([2, 1, 1, 2], Landscape.crystalHighlands),
  prismTower([1, 4, 1], Landscape.crystalHighlands),
  ciderMill([1, 2, 2, 1], Landscape.autumnWoodland),
  harvestHall([2, 4, 4, 2], Landscape.autumnWoodland),
  woodcuttersYard([1, 1, 2], Landscape.autumnWoodland),
  orchardCourt([2, 1, 1, 2], Landscape.autumnWoodland),
  treetopLookout([1, 4, 1], Landscape.autumnWoodland),
  fruitPavilion([1, 2, 2, 1], Landscape.tropicalCoast),
  islandHall([2, 4, 4, 2], Landscape.tropicalCoast),
  netLoft([1, 1, 2], Landscape.tropicalCoast),
  lagoonBaths([2, 1, 1, 2], Landscape.tropicalCoast),
  pearlTower([1, 4, 1], Landscape.tropicalCoast),
  honeyHouse([1, 3, 3, 1], Landscape.temperate),
  smokehouse([1, 3, 3, 1], Landscape.tundra),
  spiceHouse([1, 3, 3, 1], Landscape.desert),
  potionBrewery([1, 3, 3, 1], Landscape.mushroomForest),
  jeweller([1, 3, 3, 1], Landscape.crystalHighlands),
  weaversMill([1, 3, 3, 1], Landscape.autumnWoodland),
  boatHall([1, 3, 3, 1], Landscape.tropicalCoast),
  ferryInn([1, 2, 2, 1], Landscape.mistyMarsh),
  lilyHall([2, 4, 4, 2], Landscape.mistyMarsh),
  reedYard([1, 1, 2], Landscape.mistyMarsh),
  frogPond([2, 1, 1, 2], Landscape.mistyMarsh),
  heronTower([1, 4, 1], Landscape.mistyMarsh),
  lanternMaker([1, 3, 3, 1], Landscape.mistyMarsh),
  riceBarn([1, 2, 2, 1], Landscape.terracedHills),
  hillTemple([2, 4, 4, 2], Landscape.terracedHills),
  bambooWorkshop([1, 1, 2], Landscape.terracedHills),
  blossomCourt([2, 1, 1, 2], Landscape.terracedHills),
  pagoda([1, 4, 1], Landscape.terracedHills),
  noodleHouse([1, 3, 3, 1], Landscape.terracedHills),
  glassworks([1, 2, 2, 1], Landscape.volcanicIsland),
  emberHall([2, 4, 4, 2], Landscape.volcanicIsland),
  obsidianYard([1, 1, 2], Landscape.volcanicIsland),
  hotSprings([2, 1, 1, 2], Landscape.volcanicIsland),
  beaconTower([1, 4, 1], Landscape.volcanicIsland),
  foundry([1, 3, 3, 1], Landscape.volcanicIsland);

  const Landmark([this.frontage = const [], this.landscape]);
  final List<int> frontage;
  final Landscape? landscape;
  bool get houseRoof =>
      this == shop || frontage.isNotEmpty && landscape == null;

  bool get customRoof => switch (this) {
    _ when houseRoof => false,
    market || farmhouse || watermill || warehouse || boathouse => false,
    _ => true,
  };

  // Do not light windows behind a clock, lantern or covered frontage.
  bool covered(int k, int height) => switch (this) {
    _ when frontage.isNotEmpty => height > 1 && k == height - 1,
    boathouse || market || warehouse => k == 0,
    lighthouse || windmill || watermill || farmhouse => k > 0,
    church => height == 4 && k == height - 1,
    watchtower || clock => k == height - 1,
    _ => false,
  };

  bool get masonry => switch (this) {
    castle ||
    church ||
    aqueduct ||
    clock ||
    bell ||
    courthouse ||
    museum => true,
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
  bool land(int x, int y) => town.heightAt(x, y) > 0 && !t.at(x, y).afloat;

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

// match complete rows after reserving waterfront sites and towers. A shop
// may join the frontage, but a competing landmark keeps the whole row out.
final _frontages = {
  for (final land in Landscape.values)
    land: [
      for (final kind in Landmark.values)
        if (kind.frontage.isNotEmpty &&
            (kind.landscape == null || kind.landscape == land))
          kind,
    ],
};

void addFrontageBuildings(Town town, Map<int, Landmark> sites) {
  final t = town.terrain, w = t.width;
  bool land(int x, int y) => town.heightAt(x, y) > 0 && !t.at(x, y).water;
  for (final i in town.storeys.keys) {
    final x = i % w, y = i ~/ w;
    if (!land(x, y) || land(x - 1, y)) continue;
    for (final kind in _frontages[t.landscape]!) {
      final row = kind.frontage;
      final reverse = row.first != town.storeys[i];
      if (reverse && row.last != town.storeys[i]) continue;
      if (land(x + row.length, y)) continue;
      var matches = true;
      for (var dx = 0; dx < row.length; dx++) {
        final h = row[reverse ? row.length - 1 - dx : dx];
        final site = sites[i + dx];
        if (!land(x + dx, y) ||
            town.storeys[i + dx] != h ||
            site != null && site != Landmark.shop) {
          matches = false;
          break;
        }
      }
      if (!matches) continue;
      for (var dx = 0; dx < row.length; dx++) {
        sites[i + dx] = kind;
      }
      break;
    }
  }
}
