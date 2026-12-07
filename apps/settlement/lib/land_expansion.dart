import 'model.dart';
import 'parcel_fields.dart';
import 'region.dart';
import 'rules.dart';
import 'local_development.dart';
import 'ecological_terrain.dart';

extension AdjoiningLand on SettlementRegion {
  static const price = 40000;

  int get parcelPrice {
    var cost = price;
    for (var i = 0; i < active.colony.world.parcels.length; i++) {
      // round up to whole coins so the quoted price matches the charge.
      cost = ((cost * 3 + 1999) ~/ 2000) * 1000;
    }
    return cost;
  }

  bool biomeKnown(EnvironmentPreset biome) =>
      biome != EnvironmentPreset.tundra ||
      freeBuild ||
      discovered.any((id) => geography.site(id).environment == biome);

  String? expansionIssue(
    EnvironmentPreset biome, {
    LandDirection direction = LandDirection.east,
  }) {
    final session = active.colony.session, world = session.world;
    if (!canSurveyEdge(active, direction)) {
      return 'The ${direction.label.toLowerCase()} edge has reached this town’s map limit. Choose another edge.';
    }
    if (world.generation?.preset == EnvironmentPreset.caverns) {
      return 'Visit a surface settlement to expand into adjoining land.';
    }
    if (!LandParcel.biomes.contains(biome)) return 'Choose a surface biome.';
    if (!biomeKnown(biome)) {
      return 'Discover Tundra in Seasonal Discoveries or the Region map first.';
    }
    if (!freeBuild && active.stage == DevelopmentStage.hamlet) {
      return 'Reach Village with four residents, earned work and a staffed Market.';
    }
    final development = localExpansionIssue(active, parcelImprovements);
    if (development != null) return development;
    if (!freeBuild && session.money < parcelPrice) {
      return 'Adjoining land costs ${Rules.coins(parcelPrice)} coins from this town.';
    }
    if (session.stroke != null) {
      return 'Finish the current construction stroke first.';
    }
    return null;
  }

  bool unlockParcel(
    EnvironmentPreset biome, {
    LandDirection direction = LandDirection.east,
  }) {
    if (expansionIssue(biome, direction: direction) != null) return false;
    return appendAdjoiningParcel(
      active,
      biome,
      direction,
      freeBuild ? 0 : parcelPrice,
    );
  }

  bool appendAdjoiningParcel(
    RegionalTown town,
    EnvironmentPreset biome,
    LandDirection direction,
    int cost, {
    bool charter = false,
  }) {
    final c = town.colony, before = c.session.world;
    if (town != active ||
        !canSurveyEdge(town, direction) ||
        c.session.stroke != null ||
        c.session.money < cost) {
      return false;
    }
    final parcel = before.adjoining(direction, biome);
    final terrain = adjoiningTerrain(town, biome, direction, charter: charter);
    final village = VillagePlan.generate(
      before,
      parcel,
      terrain,
      variedNames: active.colony.households.enabled,
    );
    village?.stamp(terrain, parcel);
    if (!c.session.purchaseParcel(
      before,
      parcel,
      terrain,
      cost,
      counter: village?.counter,
      villageRoots: [if (village != null) village.village.root],
    )) {
      return false;
    }
    c.reconcile(c.session.world);
    revealFrontier(parcel, village: village?.village);
    remember(
      'land-unlocked',
      activeId,
      '${biome.label} joined ${active.name} along its ${direction.label.toLowerCase()} edge.',
    );
    return true;
  }

  List<Lot> adjoiningTerrain(
    RegionalTown town,
    EnvironmentPreset biome,
    LandDirection direction, {
    bool charter = false,
  }) {
    final world = town.colony.world;
    final terrain = ParcelTerrain.generate(
      world,
      biome,
      direction: direction,
      fields: preparedFields(world),
      ecologicalFields: preparedEcology(world),
    );
    if (!charter ||
        (biome != EnvironmentPreset.river &&
            biome != EnvironmentPreset.braidedRiver)) {
      return terrain;
    }
    final area = world.adjoining(direction, biome);
    for (var y = area.top; y < area.bottom; y++) {
      for (var x = area.start; x < area.right; x++) {
        final side = switch (direction) {
          LandDirection.east => x - area.start,
          LandDirection.west => area.right - x - 1,
          LandDirection.north => area.bottom - y - 1,
          LandDirection.south => y - area.top,
        };
        final along = direction.horizontal ? y : x;
        final centre = 8 + (along ~/ 8).abs() % 3 - 1;
        if (side >= centre && side <= centre + 1) {
          terrain[(y - area.top) * area.width + x - area.start] = const Lot(
            terrain: Terrain.water,
          );
        }
      }
    }
    return terrain;
  }
}

abstract final class ParcelTerrain {
  // world-coordinate integer fields keep the new land independent of render and simulation RNG.
  static int field(int seed, int x, int y, int domain) =>
      ParcelFields.field(seed, x, y, domain);

  static List<Lot> generate(
    Landscape world,
    EnvironmentPreset biome, {
    LandDirection direction = LandDirection.east,
    ParcelFields? fields,
    TerrainFields? ecologicalFields,
  }) {
    final area = world.adjoining(direction, biome);
    if (world.generation?.ecological == true) {
      return EcologicalTerrain.parcel(
        world,
        area,
        ecologicalFields?.seed == world.seed
            ? ecologicalFields!
            : TerrainFields(world.seed),
      );
    }
    final result = <Lot>[];
    final center = direction.horizontal
        ? (world.top + world.bottom) ~/ 2
        : (world.left + world.right) ~/ 2;
    for (var y = area.top; y < area.bottom; y++) {
      for (var x = area.start; x < area.right; x++) {
        final cell = Cell(x, y);
        final prepared =
            fields?.seed == world.seed &&
            fields!.contains(x, y) &&
            LandParcel.biomes.contains(biome);
        final decoration = prepared ? fields.at(x, y, biome) : null;
        var terrain = decoration == null
            ? ParcelFields.terrain(
                biome,
                field(world.seed, x, y, 9011),
                field(world.seed, x, y, 9029),
                field(world.seed, x, y, 9041),
              )
            : Terrain.values[decoration & 7];
        final depth = switch (direction) {
          LandDirection.east => x - area.start,
          LandDirection.west => area.right - 1 - x,
          LandDirection.south => y - area.top,
          LandDirection.north => area.bottom - 1 - y,
        };
        final edge = switch (direction) {
          LandDirection.east => Cell(world.right - 1, y),
          LandDirection.west => Cell(world.left, y),
          LandDirection.south => Cell(x, world.bottom - 1),
          LandDirection.north => Cell(x, world.top),
        };
        if (depth == 0 ||
            depth == 1 &&
                (decoration == null
                        ? variation(world.seed, cell, 9059) % 2
                        : (decoration >> 4) & 1) ==
                    0) {
          terrain = world.at(edge).terrain;
        }
        final along = direction.horizontal ? y : x;
        if (depth > 0 &&
            (along - center).abs() <= 2 &&
            (depth >= 2 || world.at(edge).terrain.roadAllowed)) {
          terrain = Terrain.ground;
        }
        result.add(
          Lot(
            terrain: terrain,
            grass: decoration == null
                ? variation(world.seed, cell, 9067) % 2
                : (decoration >> 3) & 1,
            scenery: terrain == Terrain.forest ? Scenery.oak : Scenery.none,
          ),
        );
      }
    }
    return result;
  }
}
