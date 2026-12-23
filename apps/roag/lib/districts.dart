part of 'details.dart';

enum District { harbour, market, craft, garden, civic, castle, residential }

/// the neighbourhood of a built cell, its own landmark first.
District? districtAt(TownLayout layout, int i) =>
    _districtSite(layout.landmarks[i]) ?? layout.districts[i];

// a landmark has more reach than a shop or a planted courtyard.
District? _districtSite(Landmark? site) => switch (site) {
  Landmark.boathouse ||
  Landmark.warehouse ||
  Landmark.boatHall ||
  Landmark.ferryInn ||
  Landmark.lighthouse => District.harbour,
  Landmark.market ||
  Landmark.bakery ||
  Landmark.inn ||
  Landmark.caravanserai ||
  Landmark.hollowStumpInn ||
  Landmark.fruitPavilion ||
  Landmark.teaHouse ||
  Landmark.spiceHouse ||
  Landmark.noodleHouse ||
  Landmark.ciderMill => District.market,
  Landmark.blacksmith ||
  Landmark.clockworkWorkshop ||
  Landmark.guildHall ||
  Landmark.watermill ||
  Landmark.icehouse ||
  Landmark.timberLonghouse ||
  Landmark.woodcuttersYard ||
  Landmark.netLoft ||
  Landmark.windcatcher ||
  Landmark.sporeTower ||
  Landmark.pottery ||
  Landmark.smokehouse ||
  Landmark.potionBrewery ||
  Landmark.jeweller ||
  Landmark.weaversMill ||
  Landmark.reedYard ||
  Landmark.lanternMaker ||
  Landmark.bambooWorkshop ||
  Landmark.glassworks ||
  Landmark.obsidianYard ||
  Landmark.foundry ||
  Landmark.geodeHall => District.craft,
  Landmark.farmhouse ||
  Landmark.windmill ||
  Landmark.greenhouse ||
  Landmark.vineyard ||
  Landmark.waterGarden ||
  Landmark.oasisPavilion ||
  Landmark.lanternTree ||
  Landmark.orchardCourt ||
  Landmark.lagoonBaths ||
  Landmark.treetopLookout ||
  Landmark.honeyHouse ||
  Landmark.riceBarn ||
  Landmark.frogPond ||
  Landmark.blossomCourt ||
  Landmark.hotSprings ||
  Landmark.glowcapNursery => District.garden,
  Landmark.castle || Landmark.watchtower => District.castle,
  Landmark.clock ||
  Landmark.bell ||
  Landmark.church ||
  Landmark.library ||
  Landmark.schoolhouse ||
  Landmark.theatre ||
  Landmark.courthouse ||
  Landmark.museum ||
  Landmark.townHall ||
  Landmark.bathhouse ||
  Landmark.mountainLodge ||
  Landmark.harvestHall ||
  Landmark.islandHall ||
  Landmark.pearlTower ||
  Landmark.lilyHall ||
  Landmark.heronTower ||
  Landmark.hillTemple ||
  Landmark.pagoda ||
  Landmark.emberHall ||
  Landmark.beaconTower ||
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
    final sites = _districtSites();
    final seen = <Object, District?>{};
    for (final e in layout.houses.entries) {
      final i = e.key, house = e.value, plan = layout.complexes[i];
      // a shared roof or a whole wing takes one reading, even over a lane.
      final district = seen.putIfAbsent(
        plan ?? house.origin,
        () => _districtFor(house, plan, sites),
      );
      if (district != null) layout.districts[i] = district;
    }
  }

  // what each cell adds to the neighbourhoods around it, looked up once:
  // whose building stands there, and the themes it offers with their reach.
  _Sites _districtSites() {
    final n = town.terrain.ground.length, docksByHouse = docks.values.toSet();
    final owner = List<Object?>.filled(n, null);
    final offers = List<List<(District, int)>?>.filled(n, null);
    void offer(int i, District theme, int reach) =>
        (offers[i] ??= []).add((theme, reach));
    for (final MapEntry(key: j, value: house) in layout.houses.entries) {
      final plan = layout.complexes[j], site = layout.landmarks[j];
      owner[j] = plan ?? house.origin;
      final theme = switch (plan?.form) {
        BuildingForm.castle => District.castle,
        BuildingForm.canal => District.harbour,
        BuildingForm.cloister || BuildingForm.terraces => District.garden,
        BuildingForm.hall => District.civic,
        _ => _districtSite(site),
      };
      if (theme != null) offer(j, theme, 9);
      if (docksByHouse.contains(j)) offer(j, District.harbour, 8);
      if (site == Landmark.shop) offer(j, District.market, 5);
    }
    for (final MapEntry(key: j, value: kind) in spaces.entries) {
      final theme = switch (kind) {
        Kind.park || Kind.field || Kind.orchard => District.garden,
        Kind.square => District.civic,
        Kind.promenade => District.harbour,
        Kind.stall => District.market,
        _ => null,
      };
      if (theme != null) offer(j, theme, 7);
    }
    for (final j in gardens) {
      offer(j, District.garden, 5);
    }
    return (owner: owner, offers: offers);
  }

  District? _districtFor(House house, Complex? plan, _Sites sites) {
    final self = plan ?? house.origin;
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
        final other = sites.owner[j];
        if (other != null) {
          density++;
          if (town.storeys[j]! >= 3) tall++;
          neighbour |= other != self;
        }
        for (final (theme, reach)
            in sites.offers[j] ?? const <(District, int)>[]) {
          offer(theme, reach - distance);
        }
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

typedef _Sites = ({List<Object?> owner, List<List<(District, int)>?> offers});
