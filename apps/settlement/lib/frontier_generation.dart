import 'model.dart';
import 'local_village.dart';

// version six is used only for the three new presets; legacy generators are unchanged.
abstract final class FrontierGeneration {
  static (Landscape, LocalVillage) create(
    String input,
    EnvironmentPreset preset, {
    bool variedNames = false,
  }) {
    if (!preset.newFrontier) {
      throw ArgumentError('A new frontier preset is required.');
    }
    final seed = seedNumber(input), lots = <Lot>[];
    const width = 40, height = 30;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final c = Cell(x, y),
            n = variation(seed, c, 20849),
            coarse = variation(seed, Cell(x ~/ 3, y ~/ 3), 20857) % 100;
        final starter = x <= 11 && y >= 10 && y <= 22;
        final hamlet = x >= 21 && x <= 38 && y >= 1 && y <= 20;
        var terrain = Terrain.ground;
        if (preset == EnvironmentPreset.sunlands) {
          if (!starter && !hamlet && coarse < 20) terrain = Terrain.rock;
          if ((x - 29) * (x - 29) + (y - 25) * (y - 25) <= 5 ||
              (x == 5 && y == 18)) {
            terrain = Terrain.water;
          }
        } else if (preset == EnvironmentPreset.emberlands) {
          if (!starter && !hamlet && coarse < 58) terrain = Terrain.rock;
          // a cooled, connected corridor links the inhabited pockets.
          if (y >= 14 && y <= 16 && x >= 8 && x <= 24) terrain = Terrain.ground;
          if (x == 10 && (y == 16 || y == 17)) terrain = Terrain.rock;
          if (x == 5 && y == 18) terrain = Terrain.water;
        } else {
          final northX = 9 + variation(seed, const Cell(0, 0), 20909) % 3;
          final southX = 30 + variation(seed, const Cell(0, 0), 20921) % 3;
          final north =
              (x - northX) * (x - northX) * 4 + (y - 4) * (y - 4) * 9 <= 81;
          final southeast =
              (x - southX) * (x - southX) * 4 + (y - 26) * (y - 26) * 25 <= 100;
          final fringe =
              y != 14 &&
              ((x == 12 && y >= 10 && y <= 22) ||
                  (x == 20 && y >= 1 && y <= 20)) &&
              coarse >= 45;
          terrain = starter || hamlet || north || southeast || fringe
              ? Terrain.ground
              : Terrain.water;
          if ((starter || hamlet) &&
              y != 15 &&
              !((x < 10 && y >= 13 && y <= 18)) &&
              n % 19 == 0) {
            terrain = Terrain.forest;
          }
        }
        final road = x <= 9 && y == 15;
        if (road) terrain = Terrain.ground;
        lots.add(
          Lot(
            grass: n % 2,
            terrain: terrain,
            path: road,
            scenery: terrain == Terrain.forest ? Scenery.oak : Scenery.none,
          ),
        );
      }
    }
    var counter = 1;
    void put(Cell c, Lot l) {
      lots[c.y * width + c.x] = l;
    }

    for (final c in [
      const Cell(2, 14),
      const Cell(4, 14),
      const Cell(6, 14),
      const Cell(3, 16),
    ]) {
      put(
        c,
        Lot(
          trace: Trace.pad,
          cottage: variation(seed, c, 20873) % 2,
          cottageId: 'home-${counter++}',
        ),
      );
    }
    for (final (c, p) in [
      (const Cell(7, 14), Place.market),
      (const Cell(7, 16), Place.workshop),
      (const Cell(5, 16), Place.garden),
      (const Cell(8, 14), Place.hall),
    ]) {
      put(
        c,
        Lot(trace: Trace.pad, place: p, placeId: '${p.name}-${counter++}'),
      );
    }
    if (preset != EnvironmentPreset.tidalIsles) {
      put(const Cell(5, 17), const Lot(terrain: Terrain.water));
    }
    final generation = GenerationInfo(
      canonicalSeed(input),
      preset,
      variation(seed, const Cell(0, 0), 20879) % 4,
      version: 6,
    );
    final bare = Landscape(
      seed,
      width,
      height,
      lots,
      nextCottageId: counter,
      generation: generation,
    );
    final area = LandParcel.area(21, 1, 18, 20, preset, LandDirection.east);
    final terrain = [
      for (var y = area.top; y < area.bottom; y++)
        for (var x = area.start; x < area.right; x++) bare.at(Cell(x, y)),
    ];
    final plan = VillagePlan.generate(
      bare,
      area,
      terrain,
      variedNames: variedNames,
    );
    if (plan == null) throw StateError('Missing frontier community.');
    for (final e in plan.patch.entries) {
      put(e.key, e.value);
    }
    // oasis/crater gardens are placed beside an actual spring, not a cosmetic tint.
    if (preset != EnvironmentPreset.tidalIsles) {
      final farm = plan.patch.entries
          .firstWhere((e) => e.value.place == Place.garden)
          .key;
      final candidates =
          [
            for (var dy = -3; dy <= 3; dy++)
              for (var dx = -3; dx <= 3; dx++)
                if (dx.abs() + dy.abs() <= 3 && dx.abs() + dy.abs() > 0)
                  Cell(farm.x + dx, farm.y + dy),
          ]..sort(
            (a, b) =>
                variation(seed, a, 20887).compareTo(variation(seed, b, 20887)),
          );
      final spring = candidates.firstWhere(
        (c) =>
            bare.contains(c) &&
            lots[c.y * width + c.x].buildingId == null &&
            !lots[c.y * width + c.x].path,
      );
      put(spring, const Lot(terrain: Terrain.water));
    }
    final raw = plan.village;
    final village = LocalVillage(
      '${switch (preset) {
        EnvironmentPreset.sunlands => 'Oasis',
        EnvironmentPreset.emberlands => 'Caldera',
        _ => 'Lagoon',
      }} ${raw.name.split(' ').last}',
      raw.layout,
      raw.orientation,
      raw.origin,
      raw.root,
      raw.homes,
      raw.growthPlots,
    );
    return (
      Landscape(
        seed,
        width,
        height,
        lots,
        nextCottageId: plan.counter,
        generation: generation,
        villageRoots: [village.root],
      ),
      village,
    );
  }
}
