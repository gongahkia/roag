part of 'region.dart';

extension TerrainExpeditions on SettlementRegion {
  bool get terrainExpeditions => connectedCharters || researchOnlyConstruction;

  void discoverFromConstruction(BrushStroke stroke) {
    discoverFromWork(active, stroke.before, stroke.changed);
  }

  void discoverFromWork(
    RegionalTown town,
    Landscape beforeWorld,
    Iterable<Cell> cells,
  ) {
    final world = town.colony.world;
    if (!terrainExpeditions || identical(beforeWorld, world)) return;
    final candidates = <(Cell, ExpeditionTerrain, bool)>[];
    for (final cell in cells) {
      final before = beforeWorld.at(cell), after = world.at(cell);
      if (before.clearable &&
          after.terrain == Terrain.ground &&
          !after.clearable) {
        if (before.terrain == Terrain.forest || before.scenery == Scenery.oak) {
          candidates.add((cell, ExpeditionTerrain.woodland, false));
        } else if (before.terrain == Terrain.marsh) {
          candidates.add((cell, ExpeditionTerrain.marsh, false));
        }
      } else if (after.road == RoadKind.mountainCut && !before.path) {
        if (_surveyedExit(beforeWorld, world, cell) case final bank?) {
          candidates.add((bank, ExpeditionTerrain.mountain, true));
        }
      } else if (after.bridge != null &&
          before.bridge == null &&
          world.completeBridgeCells.contains(cell)) {
        candidates.add((cell, ExpeditionTerrain.river, false));
      } else if (!before.path &&
          after.path &&
          after.terrain.roadAllowed &&
          !_nearExpedition(cell, world.arrival, 10)) {
        final biome = world.biomeAt(cell);
        final terrain = switch (biome) {
          EnvironmentPreset.caverns
              when after.road == RoadKind.lantern ||
                  after.road == RoadKind.mineTrack =>
            ExpeditionTerrain.cavern,
          EnvironmentPreset.sunlands ||
          EnvironmentPreset.paintedBadlands => ExpeditionTerrain.drylands,
          EnvironmentPreset.highlands ||
          EnvironmentPreset.pineUplands ||
          EnvironmentPreset.tundra ||
          EnvironmentPreset.graniteFjord => ExpeditionTerrain.upland,
          _ when after.terrain == Terrain.marsh => ExpeditionTerrain.marsh,
          _ => null,
        };
        if (terrain != null) candidates.add((cell, terrain, false));
      }
    }
    for (final (cell, terrain, guaranteed) in candidates) {
      recordExpedition(town, cell, terrain, guaranteed: guaranteed);
    }
  }

  Cell? _surveyedExit(Landscape before, Landscape world, Cell cell) {
    for (final (dx, dy) in const [(1, 0), (0, 1)]) {
      Cell? dryBank(int sign) {
        for (var n = 1; n <= 3; n++) {
          final next = Cell(cell.x + dx * n * sign, cell.y + dy * n * sign);
          if (!world.contains(next)) return null;
          final lot = world.at(next);
          if (lot.terrain != Terrain.rock) {
            return lot.terrain.buildable ? next : null;
          }
          if (!lot.road.mountainPass) return null;
        }
        return null;
      }

      final a = dryBank(-1), b = dryBank(1);
      if (a == null || b == null) continue;
      return before.activePaths.contains(b) && !before.activePaths.contains(a)
          ? a
          : b;
    }
    return null;
  }

  bool recordExpedition(
    RegionalTown town,
    Cell origin,
    ExpeditionTerrain terrain, {
    bool guaranteed = false,
  }) {
    if (!terrainExpeditions || frontier.length >= 960) return false;
    final world = town.colony.world;
    if (!world.contains(origin)) return false;
    final score = variation(world.seed, origin, 35191 + terrain.index * 211);
    if (!guaranteed && score % 6 != 0) return false;
    final previous = frontier
        .where((find) => find.site == town.siteId)
        .toList();
    final expeditions = previous.where((f) => f.expedition != null);
    if (expeditions.length >= 24 ||
        expeditions.any(
          (f) => _nearExpedition(
            f.expeditionOrigin!,
            origin,
            f.expedition == terrain ? 7 : 0,
          ),
        )) {
      return false;
    }
    final taken = previous.map((f) => f.cell).toSet();
    Cell? destination;
    var parcel = -1;
    // Search a bounded area close enough to visit. A road can be extended
    // to an initially hidden bank without generating terrain or residents.
    for (var distance = 0; distance <= 5 && destination == null; distance++) {
      final candidates = <Cell>[];
      for (var dy = -distance; dy <= distance; dy++) {
        final dx = distance - dy.abs();
        for (final x in dx == 0 ? [origin.x] : [origin.x - dx, origin.x + dx]) {
          final cell = Cell(x, origin.y + dy);
          if (!world.contains(cell) || taken.contains(cell)) continue;
          final lot = world.at(cell);
          if (lot.terrain != Terrain.ground ||
              lot.buildingId != null ||
              lot.scenery != Scenery.none) {
            continue;
          }
          candidates.add(cell);
        }
      }
      if (candidates.isEmpty) continue;
      destination = candidates[score % candidates.length];
      parcel = world.parcels.indexWhere(
        (area) => area.contains(destination!.x, destination.y),
      );
    }
    if (destination == null ||
        !_findArea(world, parcel).contains(destination.x, destination.y)) {
      return false;
    }
    final area = _findArea(world, parcel);
    final village =
        score % 5 == 0 &&
        world.villageRoots.length < Landscape.villageRootLimit &&
        VillagePlan.generate(
              world,
              area,
              const [],
              existing: true,
              avoid: taken,
            ) !=
            null;
    final kind = village
        ? FrontierKind.village
        : switch (score % 5) {
            1 || 2 => FrontierKind.ruins,
            _ => FrontierKind.treasure,
          };
    final find = FrontierFind(
      town.siteId,
      parcel,
      destination,
      kind,
      expedition: terrain,
      expeditionOrigin: origin,
    )..reportedAt = clock;
    if (kind == FrontierKind.ruins) {
      find.ruinTheme = switch (terrain) {
        ExpeditionTerrain.mountain ||
        ExpeditionTerrain.upland => RuinTheme.gate,
        ExpeditionTerrain.woodland => RuinTheme.starChapel,
        ExpeditionTerrain.cavern => RuinTheme.buriedArchive,
        _ => RuinTheme.colonnade,
      };
    }
    frontier.add(find);
    frontierReportRevision++;
    almanac.see('expedition:${terrain.name}');
    remember(
      'frontier-report',
      town.siteId,
      '${terrain.report} ${find.label} was marked on the map.',
    );
    return true;
  }
}
