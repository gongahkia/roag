part of 'details.dart';

enum District { harbour, market, craft, garden, civic, castle, residential }

/// the neighbourhood of a built cell, its own landmark first.
District? districtAt(TownLayout layout, int i) =>
    _districtSite(layout.landmarks[i]) ?? layout.districts[i];

// a landmark has more reach than a shop or a planted courtyard.
District? _districtSite(Landmark? site) => switch (site) {
  Landmark.boathouse ||
  Landmark.warehouse ||
  Landmark.lighthouse => District.harbour,
  Landmark.market ||
  Landmark.bakery ||
  Landmark.inn ||
  Landmark.caravanserai ||
  Landmark.hollowStumpInn => District.market,
  Landmark.blacksmith ||
  Landmark.clockworkWorkshop ||
  Landmark.guildHall ||
  Landmark.watermill ||
  Landmark.icehouse ||
  Landmark.timberLonghouse ||
  Landmark.windcatcher ||
  Landmark.sporeTower ||
  Landmark.geodeHall => District.craft,
  Landmark.farmhouse ||
  Landmark.windmill ||
  Landmark.greenhouse ||
  Landmark.vineyard ||
  Landmark.waterGarden ||
  Landmark.oasisPavilion ||
  Landmark.lanternTree ||
  Landmark.glowcapNursery => District.garden,
  Landmark.castle || Landmark.watchtower => District.castle,
  Landmark.clock ||
  Landmark.bell ||
  Landmark.church ||
  Landmark.library ||
  Landmark.schoolhouse ||
  Landmark.theatre ||
  Landmark.courthouse ||
  Landmark.townHall ||
  Landmark.bathhouse ||
  Landmark.mountainLodge ||
  Landmark.hearthHall ||
  Landmark.domedPalace ||
  Landmark.minaret ||
  Landmark.mushroomLibrary ||
  Landmark.crystalObservatory ||
  Landmark.crystalCathedral ||
  Landmark.floatingShrine ||
  Landmark.prismTower => District.civic,
  null || Landmark.shop || Landmark.aqueduct => null,
};

extension on Details {
  void _districts() {
    if (town.storeys.length < 3) return;
    final docksByHouse = docks.values.toSet();
    final seen = <Object, District?>{};
    for (final e in layout.houses.entries) {
      final i = e.key, house = e.value, plan = layout.complexes[i];
      // a shared roof or a whole wing takes one reading, even over a lane.
      final district = seen.putIfAbsent(
        plan ?? house.origin,
        () => _districtFor(house, plan, docksByHouse),
      );
      if (district != null) layout.districts[i] = district;
    }
  }

  District? _districtFor(House house, Complex? plan, Set<int> docksByHouse) {
    final t = town.terrain, w = t.width;
    final left = plan?.left ?? house.origin % w;
    final top = plan?.top ?? house.origin ~/ w;
    final right = plan?.right ?? left + house.span - 1;
    final bottom = plan?.bottom ?? top + (house.deep ? 1 : 0);
    var density = 0, tall = 0, green = 0, water = 0;
    var neighbour = false, best = 0;
    District? winner;
    void offer(District theme, int score) {
      if (score > best) {
        winner = theme;
        best = score;
      }
    }

    // Manhattan distance to the footprint. Equal scores keep the first
    // site in map order, independent of when the blocks were placed.
    for (var y = top - 4; y <= bottom + 4; y++) {
      final dy = (y - y.clamp(top, bottom)).abs();
      for (var x = left - 4 + dy; x <= right + 4 - dy; x++) {
        if (!t.inside(x, y)) continue;
        final j = t.index(x, y), g = t.ground[j];
        final dx = (x - x.clamp(left, right)).abs(), distance = dy + dx;
        if (dx <= 2 && dy <= 2) {
          if (g.water || g == Ground.beach) water++;
          if (g == Ground.forest || g == Ground.wetland) green++;
        }
        final other = layout.houses[j];
        if (other != null) {
          density++;
          if (town.storeys[j]! >= 3) tall++;
          neighbour |=
              (layout.complexes[j] ?? other.origin) != (plan ?? house.origin);
          final site = layout.landmarks[j];
          final theme = switch (layout.complexes[j]?.form) {
            BuildingForm.castle => District.castle,
            BuildingForm.canal => District.harbour,
            BuildingForm.cloister || BuildingForm.terraces => District.garden,
            BuildingForm.hall => District.civic,
            _ => _districtSite(site),
          };
          if (theme != null) offer(theme, 9 - distance);
          if (docksByHouse.contains(j)) {
            offer(District.harbour, 8 - distance);
          }
          if (site == Landmark.shop) offer(District.market, 5 - distance);
        }
        final space = switch (spaces[j]) {
          Kind.park || Kind.field || Kind.orchard => District.garden,
          Kind.square => District.civic,
          Kind.promenade => District.harbour,
          Kind.stall => District.market,
          _ => null,
        };
        if (space != null) offer(space, 7 - distance);
        if (gardens.contains(j)) offer(District.garden, 5 - distance);
      }
    }
    if (!neighbour || density < 3) return null;
    if (water >= 2) offer(District.harbour, 4);
    if (green >= 3) offer(District.garden, 3);
    if (density >= 8) {
      offer(tall >= 3 ? District.civic : District.market, 3);
    }
    return winner ?? District.residential;
  }
}
