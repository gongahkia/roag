import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/navigation.dart';

import 'support/reference_navigation.dart' as reference;

void main() {
  test(
    'compact fields preserve original distances and exact weighted route ties',
    () {
      final roads = RoadKind.values
          .where((road) => !road.mountainPass)
          .toList();
      for (var seed = 0; seed < 8; seed++) {
        final world = Landscape(seed, 24, 16, [
          for (var y = 0; y < 16; y++)
            for (var x = 0; x < 24; x++)
              Lot(
                path: y.isOdd || x % 5 == 0,
                road: roads[(x + y + seed) % roads.length],
                terrain: (x + y) % 7 == 0 ? Terrain.marsh : Terrain.ground,
              ),
        ]);
        world.setFerryLinks({const Cell(0, 1): (const Cell(20, 13), 3.0)});
        final nav = Navigation(world, rain: true),
            old = reference.ReferenceNavigation(world, rain: true);
        for (var pass = 0; pass < 2; pass++) {
          for (final start in [
            const Cell(0, 1),
            const Cell(10, 7),
            const Cell(20, 13),
          ]) {
            for (final goal in world.cells.where(nav.valid)) {
              expect(nav.distance(start, goal), old.distance(start, goal));
              expect(nav.route(start, goal), old.route(start, goal));
            }
          }
          world.closeRoads({const Cell(10, 7), const Cell(5, 3)});
          nav.invalidate(world, raining: false);
          old.invalidate(world, raining: false);
        }
      }
    },
  );
  test(
    'sparse maximum maps keep repeated fields without full-map payloads',
    () {
      final world = Landscape(202, 120, 110, [
        for (var y = 0; y < 110; y++)
          for (var x = 0; x < 120; x++) Lot(path: y < 2),
      ]);
      final nav = Navigation(world);
      final goals = world.cells.where(nav.valid).skip(1).take(200).toList();
      final before = [for (final g in goals) nav.route(const Cell(0, 0), g)];
      for (var i = 0; i < goals.length; i++) {
        expect(nav.route(const Cell(0, 0), goals[i]), before[i]);
      }
      expect(nav.fieldsBuilt, 200);
      expect(nav.cacheEvictions, 0);
      expect(nav.cachedFieldBytes, 200 * 240 * 12);
    },
  );
}
