part of 'colony.dart';

class HabitatPatch {
  final Set<Place> kinds;
  final Set<String> plants;
  final int water, wet, trees;
  const HabitatPatch(this.kinds, this.plants, this.water, this.wet, this.trees);
}

extension LivingHabitats on Colony {
  void _indexHabitats() {
    if (identical(_habitatWorld, world)) return;
    _habitatWorld = world;
    _plantSites = world.places.entries
        .where((e) => kind(e.key)?.habitatPlant == true)
        .toList();
    _nearPlants.clear();
    _habitatTerrain.clear();
  }

  HabitatPatch habitatPatch(Cell cell) {
    _indexHabitats();
    final nearby = _nearPlants.putIfAbsent(
      cell,
      () => _plantSites
          .where(
            (e) => (e.value.x - cell.x).abs() + (e.value.y - cell.y).abs() <= 3,
          )
          .toList(),
    );
    final terrain = _habitatTerrain.putIfAbsent(cell, () {
      var water = 0, wet = 0, trees = 0;
      for (var y = -3; y <= 3; y++) {
        for (var x = -3 + y.abs(); x <= 3 - y.abs(); x++) {
          final c = Cell(cell.x + x, cell.y + y);
          if (!world.contains(c)) continue;
          final lot = world.at(c);
          if (lot.terrain == Terrain.water && !lot.path) water++;
          if ([Terrain.water, Terrain.marsh].contains(lot.terrain)) wet++;
          if (lot.terrain == Terrain.forest || lot.scenery == Scenery.oak) {
            trees++;
          }
        }
      }
      return (water, wet, trees);
    });
    final kinds = <Place>{}, plants = <String>{};
    var trees = terrain.$3;
    for (final p in nearby) {
      if (placeAccess(p.key) == null) continue;
      final type = kind(p.key)!;
      kinds.add(type);
      plants.add(HabitatPlant.sprite(type, p.key, world.seed));
      if ([
        Place.shadeGrove,
        Place.palmGrove,
        Place.coniferGrove,
      ].contains(type)) {
        trees++;
      }
    }
    return HabitatPatch(kinds, plants, terrain.$1, terrain.$2, trees);
  }

  bool get fairHabitatSeason =>
      (season == Season.spring || season == Season.summer) &&
      !climate.covered(clock);
  bool habitatKeeperNear(Cell cell) {
    for (var y = -4; y <= 4; y++) {
      for (var x = -4 + y.abs(); x <= 4 - y.abs(); x++) {
        final c = Cell(cell.x + x, cell.y + y);
        if (!world.contains(c)) continue;
        final lot = world.at(c), id = lot.placeId;
        if (lot.place == Place.wetlandSanctuary &&
            id != null &&
            placeAccess(id) != null &&
            workers(id) > 0 &&
            workSourceAvailable(id)) {
          return true;
        }
      }
    }
    return false;
  }

  List<OutdoorAnimal> habitatFauna(String id) {
    final cell = world.places[id], type = kind(id);
    if (cell == null ||
        type == null ||
        placeAccess(id) == null ||
        phase == 'Night') {
      return const [];
    }
    if (type == Place.pasture) {
      return workers(id) > 0 ? const [OutdoorAnimal.cow] : const [];
    }
    if (type == Place.chickenCoop) {
      return workers(id) > 0
          ? [
              OutdoorAnimal.rooster,
              if (habitatPatch(cell).kinds.contains(Place.flowerBed))
                OutdoorAnimal.turkey,
            ]
          : const [];
    }
    if (type == Place.duckPond) {
      return workers(id) > 0 && workSourceAvailable(id)
          ? [
              OutdoorAnimal.duck,
              if (habitatPatch(cell).kinds.contains(Place.plantNursery) &&
                  nearbyWater(world, cell, 2) >= 3)
                (Appearance.identityHash(id).isEven
                    ? OutdoorAnimal.dolphinFish
                    : OutdoorAnimal.blueAquatic),
            ]
          : const [];
    }
    if (type == Place.wetlandSanctuary) {
      return workers(id) > 0 && workSourceAvailable(id)
          ? [
              OutdoorAnimal.hippo,
              if (habitatPatch(cell).kinds.contains(Place.coniferGrove) &&
                  habitatPatch(cell).trees >= 3)
                OutdoorAnimal.elephant,
            ]
          : const [];
    }
    if ([Place.foragingCamp, Place.rangerLodge].contains(type)) {
      if (workers(id) == 0 ||
          !workSourceAvailable(id) ||
          season == Season.winter ||
          climate.covered(clock)) {
        return const [];
      }
      return OutdoorAnimal.forOutpost(type, world.seed, id);
    }
    if (!type.habitatPlant) return const [];
    final patch = habitatPatch(cell);
    return [
      if (journeyLife?.call() == true &&
          fairHabitatSeason &&
          [Place.reedGarden, Place.shadeGrove, Place.flowerBed].contains(type))
        OutdoorAnimal.wingedVisitors[Appearance.identityHash(
              '$id:${world.seed}',
            ) %
            3],
      if (type == Place.flowerBed && fairHabitatSeason)
        (Appearance.identityHash(id).isEven
            ? OutdoorAnimal.butterflyRose
            : OutdoorAnimal.butterflyBlue),
      if (type == Place.plantNursery) ...[
        OutdoorAnimal.mouse,
        if (fairHabitatSeason) OutdoorAnimal.hornet,
      ],
      if (type == Place.coniferGrove && season != Season.winter)
        OutdoorAnimal.spinyVisitor,
      if (type == Place.dryGarden &&
          fairHabitatSeason &&
          patch.kinds.contains(Place.plantNursery))
        OutdoorAnimal.lizard,
      if (type == Place.meadow && fairHabitatSeason) OutdoorAnimal.butterfly,
      if ([Place.meadow, Place.dryGarden].contains(type) &&
          season != Season.winter)
        OutdoorAnimal.beetle,
      if (type == Place.reedGarden && patch.wet > 0 && season != Season.winter)
        OutdoorAnimal.snail,
      if ([
        Place.shadeGrove,
        Place.palmGrove,
        Place.coniferGrove,
      ].contains(type)) ...[
        OutdoorAnimal.youngRabbit,
        if (patch.trees >= 2 && !climate.covered(clock)) OutdoorAnimal.hawk,
      ],
    ];
  }

  double habitatMultiplier(String? id) {
    _indexHabitats();
    if (_plantSites.isEmpty ||
        id == null ||
        ![Place.garden, Place.pasture, Place.duckPond].contains(kind(id)) ||
        placeAccess(id) == null ||
        workers(id) == 0) {
      return 1;
    }
    final cell = world.places[id]!, patch = habitatPatch(cell);
    if (kind(id) == Place.pasture) {
      return patch.kinds.contains(Place.meadow) ? 1.10 : 1;
    }
    if (kind(id) == Place.duckPond) {
      return patch.kinds.contains(Place.reedGarden) && patch.wet > 0 ? 1.08 : 1;
    }
    var bonus = 0.0;
    if (patch.kinds.contains(Place.meadow) && fairHabitatSeason) bonus += .08;
    if (patch.kinds.any((p) => p == Place.meadow || p == Place.dryGarden) &&
        season != Season.winter) {
      bonus += .04;
    }
    if (patch.kinds.contains(Place.reedGarden) &&
        patch.wet > 0 &&
        season != Season.winter &&
        !habitatKeeperNear(cell)) {
      bonus -= .05;
    }
    if (patch.kinds.any((p) => p == Place.shadeGrove || p == Place.palmGrove) &&
        !(patch.trees >= 2 && !climate.covered(clock))) {
      bonus -= .03;
    }
    return (1 + bonus).clamp(.85, 1.15);
  }

  void completeNatureVisit(Resident person) {
    final id = person.destination, cell = world.places[id];
    if (id == null ||
        cell == null ||
        kind(id)?.natureVenue != true ||
        person.activity != Activity.socialising ||
        person.socialProgress < Rules.socialDuration ||
        placeAccess(id) != person.cell ||
        !staffed(id)) {
      return;
    }
    natureVisits = math.min(1000000000, natureVisits + 1);
    lastNatureVisit = clock;
    final patch = habitatPatch(cell), seen = <OutdoorAnimal>{};
    void observe(String owner) {
      final home = world.places[owner], approach = placeAccess(owner);
      if (home == null || approach == null) return;
      for (final animal in habitatFauna(owner)) {
        if (animal.pose(
              world: world,
              home: home,
              approach: approach,
              id: owner,
              clock: clock,
              greeting: owner == id || occupancy(owner) > 0,
            ) !=
            null) {
          seen.add(animal);
        }
      }
    }

    observe(id);
    for (var y = -3; y <= 3; y++) {
      for (var x = -3 + y.abs(); x <= 3 - y.abs(); x++) {
        final c = Cell(cell.x + x, cell.y + y);
        if (!world.contains(c)) continue;
        final other = world.at(c).placeId;
        if (other != null &&
            [
              Place.foragingCamp,
              Place.rangerLodge,
              Place.pasture,
              Place.chickenCoop,
              Place.duckPond,
              Place.wetlandSanctuary,
            ].contains(kind(other))) {
          observe(other);
        }
      }
    }
    natureObserved.addAll(seen.map((a) => a.species));
    if (seen.isNotEmpty || patch.plants.length >= 2) {
      person.natureBenefitUntil = clock + Rules.natureDuration;
    }
  }

  String habitatDetails(String id) {
    final cell = world.places[id];
    if (cell == null) return '';
    final type = kind(id)!, patch = habitatPatch(cell);
    if ([Place.foragingCamp, Place.rangerLodge].contains(type)) {
      final fauna = habitatFauna(id);
      return 'Woodland cells within three steps: ${timberCount(id)}. '
          '${workSourceAvailable(id) ? 'Woodland supports work.' : 'Woodland is insufficient; work is held.'}\n'
          '${fauna.isEmpty ? 'No wildlife visits active now.' : 'Supported visits: ${fauna.map((a) => a.label).join(', ')}.'} '
          'Working outposts support up to two woodland visitors during daylight outside winter, rain and snow.\n';
    }
    final relevant =
        type.natureVenue ||
        [Place.garden, Place.pasture, Place.chickenCoop].contains(type);
    if (!relevant) return '';
    final fauna = habitatFauna(id);
    final multiplier = habitatMultiplier(id),
        delta = ((multiplier - 1) * 100).round();
    return 'Habitat: ${patch.plants.length} connected plant forms nearby · ${patch.water} open water cells.\n'
        '${fauna.isEmpty ? 'No habitat fauna active here now.' : 'Supported fauna: ${fauna.map((a) => a.label).join(', ')}.'}\n'
        '${type.producesProvisions ? 'Current habitat output: ${delta >= 0 ? '+' : ''}$delta%. ' : ''}'
        '${type.habitatPlant ? 'Completed nature visits can grant +${Rules.natureBenefit} mood for ${Rules.natureDuration.round()}s. ' : ''}'
        'Meadows pollinate (+8%) in fair warm seasons and support compost (+4%). Groves shelter rabbits; two nearby trees support hawks. Wet gardens can bring crop-feeding snails (−5%); a working sanctuary keeper within four tiles removes that pressure.\n';
  }

  String get habitatSummary {
    _indexHabitats();
    final connected = _plantSites
        .where((p) => placeAccess(p.key) != null)
        .length;
    return '$connected connected planting plots · $natureVisits completed nature visits · ${natureObserved.length}/${OutdoorAnimal.habitat.length} animal forms observed.';
  }

  Map<String, Object> habitatsJson() => {
    'version': 1,
    'visits': natureVisits,
    'lastVisitAt': lastNatureVisit,
    'observed': natureObserved.toList()..sort(),
  };
  void restoreHabitats(dynamic raw) {
    if (raw == null) return;
    final allowed = OutdoorAnimal.habitat.map((a) => a.species).toSet();
    if (raw is! Map ||
        raw['version'] != 1 ||
        raw['visits'] is! int ||
        raw['visits'] < 1 ||
        raw['visits'] > 1000000000 ||
        raw['lastVisitAt'] is! num ||
        !raw['lastVisitAt'].isFinite ||
        raw['lastVisitAt'] < 0 ||
        raw['lastVisitAt'] > clock + .001 ||
        raw['observed'] is! List ||
        raw['observed'].length > allowed.length ||
        raw['observed'].any((x) => x is! String || !allowed.contains(x)) ||
        raw['observed'].toSet().length != raw['observed'].length) {
      throw const FormatException('Invalid habitat observations.');
    }
    natureVisits = raw['visits'];
    lastNatureVisit = (raw['lastVisitAt'] as num).toDouble();
    natureObserved.addAll(List<String>.from(raw['observed']));
  }
}
