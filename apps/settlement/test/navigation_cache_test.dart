import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/navigation.dart';

void main() {
  test('repeated destination sweeps reuse more than 96 weighted fields', () {
    final world = Landscape(202, 32, 32, [
      for (var y = 0; y < 32; y++)
        for (var x = 0; x < 32; x++)
          Lot(path: true, road: x % 3 == 0 ? RoadKind.stone : RoadKind.dirt),
    ]);
    final nav = Navigation(world, rain: true);
    const start = Cell(0, 0);
    final goals = world.cells.skip(1).take(150).toList();
    final routes = [for (final goal in goals) nav.route(start, goal)];
    final distances = [for (final goal in goals) nav.distance(start, goal)];
    final built = nav.fieldsBuilt;
    for (var i = 0; i < goals.length; i++) {
      expect(nav.route(start, goals[i]), routes[i]);
      expect(nav.distance(start, goals[i]), distances[i]);
    }
    expect(nav.fieldsBuilt, built);
    expect(nav.cachedFieldBytes, lessThanOrEqualTo(Navigation.cacheByteBudget));
  });

  test(
    'field payload is bounded and eviction preserves routes and invalidation',
    () {
      final world = Landscape(202, 100, 100, [
        for (var y = 0; y < 100; y++)
          for (var x = 0; x < 100; x++) Lot(path: true),
      ]);
      final nav = Navigation(world);
      const start = Cell(0, 0), goal = Cell(50, 0);
      final route = nav.route(start, goal);
      for (final target in world.cells.where((c) => c.y < 2).take(170)) {
        nav.distance(start, target);
        expect(
          nav.cachedFieldBytes,
          lessThanOrEqualTo(Navigation.cacheByteBudget),
        );
      }
      expect(nav.cacheEvictions, greaterThan(0));
      expect(nav.route(start, goal), route);
      final revision = nav.revision;
      final changed = world.replace(goal, const Lot());
      nav.invalidate(changed, raining: true);
      expect(nav.cachedFieldBytes, 0);
      expect(
        nav.route(start, const Cell(99, 0), expectedRevision: revision),
        isNull,
      );
      expect(
        nav.route(start, const Cell(99, 0)),
        Navigation(changed, rain: true).route(start, const Cell(99, 0)),
      );
    },
  );
  test(
    'cached approaches recover after a closure and ignore outside plots',
    () {
      final world = Landscape.create();
      const plot = Cell(5, 14), gate = Cell(5, 15);
      // this outside coordinate would share the plot's index without a bounds check.
      final outside = Cell(plot.x + world.width, plot.y - 1);
      expect(world.indexOf(outside), world.indexOf(plot));
      expect(world.access(plot), gate);
      expect(world.access(outside), isNull);
      expect(world.access(plot), gate);
      world.closeRoads({gate});
      expect(world.access(plot), isNull);
      expect(world.access(plot), isNull);
      world.closeRoads({});
      expect(world.access(outside), isNull);
      expect(world.access(plot), gate);
    },
  );

  test('arrival origins refresh for directed ferries and road closures', () {
    final world = Landscape(
      202,
      12,
      4,
      [
        for (var y = 0; y < 4; y++)
          for (var x = 0; x < 12; x++)
            Lot(
              path:
                  y == 1 && x >= 1 && x <= 10 || y == 2 && (x == 0 || x == 10),
            ),
      ],
      villageRoots: const [Cell(10, 2)],
    );
    const home = Cell(1, 0), local = Cell(10, 2);
    expect(world.arrivalFor(home), local);
    expect(world.arrivalFor(home), local);
    world.setFerryLinks({const Cell(1, 1): (world.arrival, 1)});
    expect(world.arrivalFor(home), world.arrival);
    world.setFerryLinks({});
    expect(world.arrivalFor(home), local);
    world.closeRoads({const Cell(10, 1)});
    expect(world.arrivalFor(home), world.arrival);
    world.closeRoads({});
    expect(world.arrivalFor(home), local);
  });
}
