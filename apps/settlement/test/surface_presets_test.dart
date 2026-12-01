import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';
import 'package:roag_settlement/world_generation.dart';

import 'colony_test.dart' show paint;

const presets = [
  EnvironmentPreset.chalkHollows,
  EnvironmentPreset.braidedRiver,
  EnvironmentPreset.heatherMoor,
];

Set<Cell> reachable(Landscape world, Cell start, bool Function(Cell) passable) {
  final found = {start}, queue = [start];
  for (var index = 0; index < queue.length; index++) {
    for (final cell in queue[index].neighbours) {
      if (world.contains(cell) && passable(cell) && found.add(cell)) {
        queue.add(cell);
      }
    }
  }
  return found;
}

int terrainComponents(Landscape world, Terrain terrain) {
  bool matches(Cell c) => world.at(c).terrain == terrain;
  final pending = world.cells.where(matches).toSet();
  var count = 0;
  while (pending.isNotEmpty) {
    pending.removeAll(reachable(world, pending.first, matches));
    count++;
  }
  return count;
}

void main() {
  for (final preset in presets) {
    test('${preset.label} seeds have distinct topology and usable starts', () {
      final shapes = <String>{};
      for (final seed in [
        ...List.generate(60, (i) => '${i - 30}'),
        'winter hills',
        '石灰岩',
      ]) {
        final world = WorldGeneration.create(seed, preset);
        expect(WorldGeneration.create(seed, preset).encode(), world.encode());
        expect(Landscape.decode(world.encode()).encode(), world.encode());
        expect(world.generation!.version, 7);
        expect(world.activePaths.length, 8);
        expect(
          world.lots.where((lot) => lot.terrain == Terrain.forest).length,
          greaterThanOrEqualTo(13),
        );
        for (var x = 0; x <= 10; x++) {
          for (var y = 11; y <= 19; y++) {
            expect(world.at(Cell(x, y)).terrain, Terrain.ground);
          }
        }
        if (preset == EnvironmentPreset.chalkHollows) {
          final dry = reachable(
            world,
            world.arrival,
            (c) => world.at(c).terrain.roadAllowed,
          );
          expect(terrainComponents(world, Terrain.water), 3);
          final pools = world.cells
              .where((c) => world.at(c).terrain == Terrain.water)
              .toSet();
          while (pools.isNotEmpty) {
            final pool = reachable(
              world,
              pools.first,
              (c) => world.at(c).terrain == Terrain.water,
            );
            pools.removeAll(pool);
            expect(pool.any((c) => c.neighbours.any(dry.contains)), isTrue);
            expect(
              pool.any(
                (c) => c.neighbours.any(
                  (n) =>
                      world.contains(n) && world.at(n).terrain == Terrain.rock,
                ),
              ),
              isTrue,
            );
          }
        } else if (preset == EnvironmentPreset.braidedRiver) {
          expect(terrainComponents(world, Terrain.water), 1);
          expect(world.oceanWater, isEmpty);
          final spans = world.cells
              .where((c) => c.y == 15 && world.at(c).terrain == Terrain.water)
              .toList();
          expect(spans.length, 4);
          expect(spans[1].x - spans[0].x, 1);
          expect(spans[3].x - spans[2].x, 1);
          expect(spans[2].x - spans[1].x, greaterThan(4));
          for (final i in [0, 2]) {
            expect(world.at(Cell(spans[i].x - 1, 15)).terrain, Terrain.ground);
            expect(
              world.at(Cell(spans[i + 1].x + 1, 15)).terrain,
              Terrain.ground,
            );
          }
        } else {
          final dry = reachable(
            world,
            world.arrival,
            (c) => world.at(c).terrain == Terrain.ground,
          );
          expect(dry.any((c) => c.x == world.right - 1), isTrue);
          expect(
            world.lots.where((l) => l.terrain == Terrain.marsh).length,
            greaterThan(100),
          );
          expect(world.lots.any((l) => l.terrain == Terrain.rock), isTrue);
        }
        shapes.add(world.lots.map((lot) => lot.terrain.index).join());
      }
      expect(shapes.length, greaterThan(50));
    });

    test('${preset.label} can build, settle and reload in both modes', () {
      for (final mode in PlayMode.values) {
        final region = WorldDraft(
          '202',
          preset,
          mode,
          true,
        ).createRegion(guidedConstruction: true);
        final colony = region.active.colony, balance = colony.session.money;
        final home = const Cell(2, 14);
        paint(colony, Tool.cottage, home);
        expect(
          colony.session.money,
          balance - (mode == PlayMode.survival ? 5000 : 0),
        );
        for (var tick = 0; tick < 240; tick++) {
          region.update(.05);
        }
        expect(colony.people.values.single.arrived, isTrue);
        final save = region.encode(), loaded = SettlementRegion.decode(save);
        expect(loaded.encode(), save);
        expect(loaded.active.colony.world.generation!.preset, preset);
        expect(PlayMode.of(loaded), mode);
        expect(loaded.active.colony.people.keys, colony.people.keys);
      }
    });
  }

  test('standard bridge construction connects both braided channels', () {
    final region = const WorldDraft(
      '202',
      EnvironmentPreset.braidedRiver,
      PlayMode.creative,
    ).createRegion();
    final colony = region.active.colony;
    final water = colony.world.cells
        .where((c) => c.y == 15 && colony.world.at(c).terrain == Terrain.water)
        .toList();
    var cursor = const Cell(7, 15);
    for (final i in [0, 2]) {
      final bank = Cell(water[i].x - 1, 15),
          farBank = Cell(water[i + 1].x + 1, 15);
      paint(colony, Tool.path, cursor, bank);
      paint(colony, Tool.bridge, bank, farBank);
      expect(colony.world.activePaths, contains(farBank));
      cursor = farBank;
    }
    final home = Cell(cursor.x, 14);
    paint(colony, Tool.cottage, home);
    expect(colony.world.access(home), cursor);
    expect(SettlementRegion.decode(region.encode()).encode(), region.encode());
  });
}
