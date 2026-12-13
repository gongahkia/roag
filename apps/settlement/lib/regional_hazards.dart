part of 'colony.dart';

const _mountains = {
  EnvironmentPreset.highlands,
  EnvironmentPreset.pineUplands,
  EnvironmentPreset.chalkHollows,
  EnvironmentPreset.paintedBadlands,
  EnvironmentPreset.graniteFjord,
  EnvironmentPreset.emberlands,
};
const _coasts = {
  EnvironmentPreset.saltCoast,
  EnvironmentPreset.tidalIsles,
  EnvironmentPreset.graniteFjord,
};

extension IncidentTerrain on IncidentKind {
  bool get isFire =>
      this == IncidentKind.fire || this == IncidentKind.forestFire;
  bool get isRaid =>
      this == IncidentKind.raiders ||
      this == IncidentKind.borderRaid ||
      this == IncidentKind.mountainBandits;
  bool get waterFlood => switch (this) {
    IncidentKind.flood ||
    IncidentKind.riverFlood ||
    IncidentKind.typhoon => true,
    _ => false,
  };

  bool get roadObstruction => switch (this) {
    IncidentKind.coldSnap ||
    IncidentKind.caveObstruction ||
    IncidentKind.rockfall ||
    IncidentKind.avalanche ||
    IncidentKind.windthrow ||
    IncidentKind.bogRoad ||
    IncidentKind.earthquake ||
    IncidentKind.eruption ||
    IncidentKind.riot => true,
    _ => false,
  };

  bool get harvestDisruption =>
      this == IncidentKind.drySpell ||
      this == IncidentKind.harvestFrost ||
      this == IncidentKind.hailstorm;
  bool get maritimeDisruption =>
      this == IncidentKind.piracy || this == IncidentKind.harbourGale;
  bool get localDisruption =>
      harvestDisruption ||
      maritimeDisruption ||
      switch (this) {
        IncidentKind.woodlandDecline ||
        IncidentKind.outbreak ||
        IncidentKind.strike ||
        IncidentKind.violentCrime => true,
        _ => false,
      };

  String? get regionalTitle => switch (this) {
    IncidentKind.riverFlood => 'River flood',
    IncidentKind.rockfall => 'Pass rockfall',
    IncidentKind.avalanche => 'Avalanche',
    IncidentKind.mountainBandits => 'Mountain bandits',
    IncidentKind.windthrow => 'Fallen timber',
    IncidentKind.bogRoad => 'Road sinking into the bog',
    IncidentKind.drySpell => 'Dry spell',
    IncidentKind.harvestFrost => 'Harvest frost',
    IncidentKind.piracy => 'Pirates off the harbour',
    IncidentKind.harbourGale => 'Harbour gale',
    IncidentKind.hailstorm => 'Hailstorm',
    IncidentKind.typhoon => 'Typhoon surge',
    IncidentKind.earthquake => 'Earthquake',
    IncidentKind.eruption => 'Volcanic eruption',
    IncidentKind.forestFire => 'Forest fire',
    IncidentKind.woodlandDecline => 'Woodland decline',
    IncidentKind.outbreak => 'Household sickness',
    IncidentKind.strike => 'Workers’ strike',
    IncidentKind.riot => 'Street unrest',
    IncidentKind.violentCrime => 'Violent crime in the district',
    IncidentKind.borderRaid => 'Border raiders',
    _ => null,
  };

  String? get regionalDescription => switch (this) {
    IncidentKind.riverFlood => 'Upstream rain has raised the river. Ordinary bank roads will close. Stone Roads, Causeways, and complete Bridges will stay open.',
    IncidentKind.avalanche => 'Snow broke loose above the unprotected cut. Retained Passes stay open; wait for the clearing crews or use another lane.',
    IncidentKind.mountainBandits => 'A band is coming down the pass for the Market. A trained Watchpost guard can meet them before they reach the stalls.',
    IncidentKind.rockfall => 'Loose stone has come down towards a road cut. Reinforce the approach or keep a second road around the slope.',
    IncidentKind.windthrow => 'High winds are bringing trees down by a road. Clear the trees beside the marked stretch or find another way around.',
    IncidentKind.bogRoad => 'Rain has softened the road beside the bog. Raise the approach with a Causeway or reroute to firmer ground.',
    IncidentKind.drySpell => 'A farm is drying out. Nearby water or a working Cistern softens the loss until the dry spell passes.',
    IncidentKind.harvestFrost => 'Frost has bitten an exposed farm. Work there will yield less until it thaws. Other farms and covered food businesses can stay open.',
    IncidentKind.piracy => 'A suspicious sail has been seen outside the harbour. Sailings will wait until it leaves. A trained guard on a nearby pier approach can drive it off early.',
    IncidentKind.harbourGale => 'Ships are staying put while the wind is up. Trade can use another working wharf until the gale passes.',
    IncidentKind.hailstorm => 'Hail has battered an open farm. Its harvest will be smaller. Keep other fields and covered food suppliers working.',
    IncidentKind.typhoon => 'A typhoon is driving water ashore. Stone Roads, Causeways and complete Bridges keep their approaches open. Connect Refuges and repair flood damage when the tide recedes.',
    IncidentKind.earthquake => 'A tremor has shaken a rocky approach. Keep another route open, reinforce roads with stone and repair weakened buildings once the shaking stops.',
    IncidentKind.eruption => 'An eruption has brought ash and falling rock onto a road below the volcanic shelf. A sheltered route and stone approaches keep the district connected. Repair damage after the ash settles.',
    IncidentKind.forestFire => 'Smoke is rising from the woodland edge. Clear a break before the flames spread and get trained Firehouse crews and Refuges on connected roads.',
    IncidentKind.woodlandDecline => 'The timber stands have thinned. The Lumber Camp yields less until the woods recover. Nearby new planting helps it reopen early.',
    IncidentKind.outbreak => 'An illness is spreading between neighbouring households. Their work suffers while they are ill. A nearby Apothecary with a worker and prepared care can contain it.',
    IncidentKind.strike => 'Workers have set down their tools. Improve town contentment and keep a Park, Hall or Chapel connected nearby to bring the district together.',
    IncidentKind.riot => 'A crowd has shut a street. Keep another route open, train the Watch, and connect a shared gathering place so neighbours can help settle it.',
    IncidentKind.violentCrime => 'A series of violent attacks has frightened this neighbourhood indoors. A trained Watch worker stationed nearby can put an end to the attacks.',
    IncidentKind.borderRaid => 'Raiders from the border are heading along the road towards a Market. A trained Watchpost guard can meet them. If they reach the stalls they can take up to 4 coins and damage the Market.',
    _ => null,
  };
}

extension RegionalHazards on Colony {
  bool _exposedMarket(String id) {
    final biome = world.biomeAt(buildingCell(id)!);
    return biome == EnvironmentPreset.frontier || _mountains.contains(biome);
  }

  List<String> _scheduledRaidTargets() => switch (challengeBand) {
    ChallengeBand.establishment => [],
    ChallengeBand.growingSettlement =>
      _raidTargets().where(_exposedMarket).toList(),
    _ => _raidTargets(),
  };

  List<String> _legacyFloodTargets() => _floodTargets()
      .where((id) => world.biomeAt(buildingCell(id)!)?.hasRiver != true)
      .toList();

  void _regionalIncidentTickets(List<IncidentKind> choices) {
    final wind = weather == WeatherKind.wind;
    final clear = weather == WeatherKind.clear;
    final rain = rainExposure >= 12;
    final snow = weather == WeatherKind.snow;
    for (final (permitted, kind, weight) in [
      (rain, IncidentKind.riverFlood, 4),
      (rain || snow, IncidentKind.rockfall, 2),
      (snow && season == Season.winter, IncidentKind.avalanche, 4),
      (clear || wind, IncidentKind.mountainBandits, 2),
      (wind, IncidentKind.windthrow, 3),
      (rain, IncidentKind.bogRoad, 2),
      (season == Season.summer && (clear || wind), IncidentKind.drySpell, 3),
      (snow || season == Season.autumn && clear, IncidentKind.harvestFrost, 2),
      (clear, IncidentKind.piracy, 3),
      (wind, IncidentKind.harbourGale, 4),
    ]) {
      if (permitted && _regionalIncidentTargets(kind).isNotEmpty) {
        choices.addAll(List.filled(weight, kind));
      }
    }
  }

  void _civicIncidentTickets(
    List<IncidentKind> choices, {
    bool distressOnly = false,
  }) {
    final rain = rainExposure >= 12;
    final wind = weather == WeatherKind.wind;
    final settled = society.satisfaction;
    final stressed = society.initialised;
    for (final (permitted, kind, weight) in [
      (
        rain && (season == Season.spring || season == Season.autumn),
        IncidentKind.hailstorm,
        3,
      ),
      ((rain || wind) && season == Season.summer, IncidentKind.typhoon, 2),
      (incidentRng % 5 == day % 5, IncidentKind.earthquake, 1),
      (incidentRng % 7 == day % 7, IncidentKind.eruption, 1),
      (wind && season == Season.summer, IncidentKind.forestFire, 3),
      (season == Season.autumn, IncidentKind.woodlandDecline, 2),
      (
        weather == WeatherKind.snow || stressed && settled < 43,
        IncidentKind.outbreak,
        2,
      ),
      (stressed && settled < 39, IncidentKind.strike, 4),
      (stressed && settled < 28, IncidentKind.riot, 3),
      (
        stressed && settled < 43 && people.length >= 12,
        IncidentKind.violentCrime,
        2,
      ),
      (people.length >= 12, IncidentKind.borderRaid, 2),
    ]) {
      if (distressOnly &&
          kind != IncidentKind.strike &&
          kind != IncidentKind.riot) {
        continue;
      }
      if (permitted && _regionalIncidentTargets(kind).isNotEmpty) {
        choices.addAll(List.filled(weight, kind));
      }
    }
  }

  bool _watchNear(Cell cell) => people.values.any(
    (r) =>
        r.activity == Activity.working &&
        kind(r.workId)?.watchStation == true &&
        ready(r) &&
        _nearDistrict(r.cell, cell, 6),
  );

  String? _nearbyCare(Cell cell, {bool needsWorker = true}) {
    for (final place in const [Place.apothecary, Place.fieldClinic]) {
      final range = place == Place.fieldClinic ? 11 : 7;
      for (final entry in places(place)) {
        if (_nearDistrict(entry.value, cell, range) &&
            placeAccess(entry.key) != null &&
            (needsWorker
                ? staffed(entry.key)
                : (servicePortions?.call(entry.key) ?? 0) > 0)) {
          return entry.key;
        }
      }
    }
    return null;
  }

  bool _careNear(Cell cell) => _nearbyCare(cell) != null;

  bool _communityRelief(Cell cell) =>
      const [
        Place.green,
        Place.hall,
        Place.chapel,
        Place.councilHouse,
        Place.commons,
      ].any(
        (place) => places(place).any(
          (entry) =>
              _nearDistrict(entry.value, cell, 7) &&
              placeAccess(entry.key) != null &&
              socialCapacity(entry.key) > 0,
        ),
      );

  double districtOutput(Resident resident) {
    final e = incident;
    if (e == null || e.state != 'disrupted') return 1;
    return switch (e.kind) {
      IncidentKind.woodlandDecline when e.target == resident.workId => .55,
      IncidentKind.strike when e.target == resident.workId => 0,
      IncidentKind.outbreak || IncidentKind.violentCrime
          when _affectedHousehold(e, resident.homeId) =>
        e.kind == IncidentKind.outbreak ? .55 : .75,
      _ => 1,
    };
  }

  bool _nearDistrict(Cell a, Cell b, int range) =>
      (a.x - b.x).abs() + (a.y - b.y).abs() <= range;

  bool _affectedHousehold(Incident e, String home) {
    final source = buildingCell(e.target), house = buildingCell(home);
    return source != null && house != null && _nearDistrict(source, house, 4);
  }

  List<String> _regionalIncidentTargets(IncidentKind kind) {
    if (kind == IncidentKind.forestFire) {
      return _fireTargets()
          .where((id) => _exposedTo(kind, id, buildingCell(id)!))
          .toList();
    }
    if (kind == IncidentKind.mountainBandits) {
      return _raidTargets()
          .where((id) => _passNear(buildingCell(id)!, 7) != null)
          .toList();
    }
    if (kind == IncidentKind.borderRaid) {
      return _raidTargets().where(_exposedMarket).toList();
    }
    if (kind.waterFlood) {
      return _floodTargets().where((id) {
        final biome = world.biomeAt(buildingCell(id)!);
        return kind == IncidentKind.typhoon
            ? _coasts.contains(biome)
            : biome?.hasRiver == true;
      }).toList();
    }
    final Iterable<MapEntry<String, Cell>> buildings = switch (kind) {
      IncidentKind.drySpell ||
      IncidentKind.harvestFrost ||
      IncidentKind.hailstorm => places(Place.garden),
      IncidentKind.woodlandDecline => places(Place.lumberCamp),
      IncidentKind.outbreak ||
      IncidentKind.violentCrime => world.cottages.entries,
      IncidentKind.strike ||
      IncidentKind.riot => [...places(Place.market), ...places(Place.workshop)],
      IncidentKind.piracy || IncidentKind.harbourGale => [
        ...places(Place.cargoWharf),
        ...places(Place.fishingWharf),
      ],
      _ => world.places.entries,
    };
    return [
      for (final building in buildings)
        if ((kind == IncidentKind.outbreak || kind == IncidentKind.violentCrime
                    ? world.access(building.value)
                    : placeAccess(building.key)) !=
                null &&
            _exposedTo(kind, building.key, building.value))
          building.key,
    ];
  }

  Cell? _passNear(Cell cell, int range, {bool exposedOnly = false}) {
    for (var distance = 1; distance <= range; distance++) {
      for (var dy = -distance; dy <= distance; dy++) {
        final dx = distance - dy.abs();
        for (final x in dx == 0 ? [cell.x] : [cell.x - dx, cell.x + dx]) {
          final check = Cell(x, cell.y + dy);
          if (!world.contains(check) || !world.activePaths.contains(check)) {
            continue;
          }
          final road = world.at(check).road;
          if (road == RoadKind.mountainCut ||
              !exposedOnly && road == RoadKind.retainedPass) {
            return check;
          }
        }
      }
    }
    return null;
  }

  bool _exposedTo(IncidentKind kind, String id, Cell cell) {
    final biome = world.biomeAt(cell);
    return switch (kind) {
      IncidentKind.avalanche => _passNear(cell, 5, exposedOnly: true) != null,
      IncidentKind.rockfall =>
        _passNear(cell, 5, exposedOnly: true) != null ||
            _mountains.contains(biome) && _terrainNear(cell, Terrain.rock, 3),
      IncidentKind.windthrow =>
        biome != EnvironmentPreset.caverns && timberCount(id) >= 3,
      IncidentKind.bogRoad =>
        {
              EnvironmentPreset.wetlands,
              EnvironmentPreset.heatherMoor,
              EnvironmentPreset.saltCoast,
              EnvironmentPreset.braidedRiver,
            }.contains(biome) &&
            _terrainNear(cell, Terrain.marsh, 2),
      IncidentKind.drySpell =>
        biome != EnvironmentPreset.caverns && !_wateredFarm(cell),
      IncidentKind.harvestFrost => !{
        EnvironmentPreset.caverns,
        EnvironmentPreset.sunlands,
        EnvironmentPreset.emberlands,
      }.contains(biome),
      IncidentKind.piracy || IncidentKind.harbourGale =>
        _coasts.contains(biome) && world.berth(cell, sailing: true) != null,
      IncidentKind.hailstorm => biome != EnvironmentPreset.caverns,
      IncidentKind.earthquake =>
        _mountains.contains(biome) && _terrainNear(cell, Terrain.rock, 4),
      IncidentKind.eruption =>
        biome == EnvironmentPreset.emberlands &&
            _terrainNear(cell, Terrain.rock, 5),
      IncidentKind.forestFire => timberCount(id) >= 4,
      IncidentKind.woodlandDecline => timberCount(id) <= 2,
      IncidentKind.outbreak => people[id]?.arrived == true && !_careNear(cell),
      IncidentKind.violentCrime =>
        people[id]?.arrived == true && !_watchNear(cell),
      IncidentKind.strike => workers(id) > 0,
      IncidentKind.riot => !_communityRelief(cell) || !_watchNear(cell),
      _ => false,
    };
  }

  bool _terrainNear(Cell cell, Terrain terrain, int range) {
    for (var dy = -range; dy <= range; dy++) {
      final width = range - dy.abs();
      for (var dx = -width; dx <= width; dx++) {
        final near = Cell(cell.x + dx, cell.y + dy);
        if (world.contains(near) && world.at(near).terrain == terrain) {
          return true;
        }
      }
    }
    return false;
  }

  bool _wateredFarm(Cell farm) =>
      nearbyWater(world, farm, 3) > 0 ||
      _workingPlaceNear(farm, Place.cistern, 4);

  double harvestIncidentMultiplier(String? id) {
    final e = incident;
    if (e == null ||
        e.target != id ||
        e.state != 'disrupted' ||
        !e.kind.harvestDisruption) {
      return 1;
    }
    final farm = buildingCell(id);
    if (e.kind == IncidentKind.drySpell &&
        farm != null &&
        (storedWaterNear?.call(farm) ?? false)) {
      return 1;
    }
    return e.kind == IncidentKind.drySpell && farm != null && _wateredFarm(farm)
        ? .9
        : .6;
  }

  bool maritimeIncidentAt(String? id) {
    final e = incident;
    return e != null &&
        e.kind.maritimeDisruption &&
        e.state == 'disrupted' &&
        e.target == id;
  }

  void _localDisruptionTick(Incident e, double dt) {
    if (clock < e.activeAt) return;
    final cell = buildingCell(e.target);
    if (cell == null) {
      _finishIncident('worksite removed');
      return;
    }
    if (world.access(cell) case final pier?
        when e.kind == IncidentKind.piracy) {
      final protected = people.values.any(
        (r) =>
            kind(r.workId)?.watchStation == true &&
            r.activity == Activity.working &&
            ready(r) &&
            travelDistance(r.cell, pier) <= 4,
      );
      if (protected) {
        e.driven = true;
        _finishIncident('the harbour watch drove off the sail');
        return;
      }
    }
    final care = e.kind == IncidentKind.outbreak ? _nearbyCare(cell) : null;
    final recovery = switch (e.kind) {
      IncidentKind.outbreak
          when care != null && (usePreparedCare?.call(care) ?? true) =>
        'care reached the households',
      IncidentKind.violentCrime when _watchNear(cell) =>
        'the Watch restored safety to the streets',
      IncidentKind.strike
          when society.satisfaction >= 50 && _communityRelief(cell) =>
        'neighbours reached an agreement and work resumed',
      IncidentKind.woodlandDecline when timberCount(e.target) >= 3 =>
        'new planting restored the timber stand',
      _ => null,
    };
    if (recovery != null) {
      _finishIncident(recovery);
      return;
    }
    if (e.state == 'warning') {
      e.state = 'disrupted';
      if (e.kind.maritimeDisruption) _invalidateBuildingUse(e.target);
    }
    e.animalProgress = math.min(45, e.animalProgress + dt);
    if (e.animalProgress < 45) return;
    if (e.kind == IncidentKind.outbreak ||
        e.kind == IncidentKind.violentCrime) {
      _householdCrisisLoss(e);
    }
    _finishIncident(switch (e.kind) {
      IncidentKind.piracy => 'the sail moved on and trade resumed',
      IncidentKind.harbourGale => 'the wind dropped and the harbour reopened',
      IncidentKind.drySpell => 'the fields recovered',
      IncidentKind.hailstorm => 'the hail passed',
      IncidentKind.woodlandDecline =>
        'woodland work resumed with the surviving trees',
      IncidentKind.outbreak => 'the illness subsided',
      IncidentKind.strike => 'work resumed after the stoppage',
      IncidentKind.violentCrime =>
        'the attacks stopped and neighbours ventured out',
      _ => 'the frost lifted',
    });
  }
}
