import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/residents.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  final t = Terrain(36);
  late Town town;
  setUp(() {
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    t.elevation.fillRange(0, t.elevation.length, 0);
    town = Town(t);
  });

  void enclose(int x, int y, int size) {
    for (var j = 0; j < size; j++) {
      town
        ..raise(x + j, y - 1)
        ..raise(x - 1, y + j)
        ..raise(x + size, y + j);
    }
  }

  test('a square routes paths and people around a removable fountain', () {
    enclose(10, 10, 3);
    final center = t.index(11, 11);
    final d = Details(town);
    expect(d.spaces.values.where((s) => s == Kind.square), hasLength(9));
    expect(d.obstacles, contains(center));
    expect(d.paths, isNot(contains(center)));
    expect(
      d.items.map((e) => e.kind),
      containsAll([Kind.bench, Kind.lamp, Kind.fountain]),
    );
    expect(
      d.layout.doors.map((i) => i + t.width).every(d.paths.containsKey),
      isTrue,
    );
    final people = Residents(town..now = 2)..sync(d, const [], 2);
    expect(people.people, isNotEmpty);
    for (var k = 0; k < 600; k++) {
      people.update(.05, .1);
      for (final p in people.people) {
        expect(t.index((p.x / 12).floor(), (p.y / 12).floor()), isNot(center));
      }
    }
    town.raise(11, 11);
    expect(Details(town).spaces.values, isNot(contains(Kind.square)));
    town.lower(11, 11);
    expect(Details(town).spaces, d.spaces);
  });

  test(
    'a large opening grows a park, keeping existing paths and water clear',
    () {
      enclose(12, 10, 5);
      final d = Details(town);
      expect(d.spaces.values.where((s) => s == Kind.park), hasLength(25));
      final plants = d.items.where((e) => e.kind == Kind.planting);
      expect(plants, isNotEmpty);
      expect(
        plants.any((e) => d.paths.containsKey(t.index(e.x, e.y))),
        isFalse,
      );
      t.ground[t.index(14, 12)] = Ground.lake;
      expect(Details(town).spaces.values, isNot(contains(Kind.park)));
    },
  );

  test('a promenade needs a continuous clear shore, in either direction', () {
    for (var j = 0; j < 4; j++) {
      town
        ..raise(10 + j, 10)
        ..raise(20, 20 + j);
      t.ground[t.index(10 + j, 12)] = Ground.deep;
      t.ground[t.index(18, 20 + j)] = Ground.lake;
    }
    final d = Details(town);
    expect(d.spaces.values.where((s) => s == Kind.promenade), hasLength(8));
    town.raise(11, 11);
    expect(
      Details(town).spaces.values.where((s) => s == Kind.promenade),
      hasLength(4),
    );
  });

  test(
    'a dense river crossing qualifies for stone, a rural one stays timber',
    () {
      for (var y = 0; y < t.height; y++) {
        t.ground[t.index(20, y)] = Ground.river;
      }
      town
        ..raise(19, 10)
        ..raise(21, 10);
      Detail crossing() =>
          Details(town).items.singleWhere((e) => e.kind == Kind.bridge);
      expect(crossing().variant, 0);
      for (final x in [18, 22]) {
        town
          ..raise(x, 10)
          ..raise(x, 11)
          ..raise(x, 12);
      }
      expect(crossing().variant, 1);
    },
  );

  test(
    'market stalls, seating and farms respect paths, yards and later growth',
    () {
      town
        ..raise(10, 10)
        ..raise(12, 10)
        ..raise(12, 10)
        ..raise(12, 10);
      for (var x = 20; x < 23; x++) {
        town
          ..raise(x, 10)
          ..raise(x, 10);
      }
      town
        ..raise(20, 11)
        ..raise(22, 11)
        ..raise(30, 20)
        ..raise(30, 20);
      final d = Details(town);
      expect(
        d.spaces.values,
        containsAll([Kind.stall, Kind.seating, Kind.orchard, Kind.field]),
      );
      for (final i in d.spaces.keys) {
        expect(
          d.yards.contains(i) ||
              d.paths.containsKey(i) ||
              town.storeys.containsKey(i),
          isFalse,
        );
      }
      town.now = 10;
      for (final e in Growth(d, 10).items.where((d) => d.kind == Kind.growth)) {
        expect(d.spaces.containsKey(t.index(e.x, e.y)), isFalse);
      }
      town.raise(30, 20);
      expect(Details(town).spaces.values, isNot(contains(Kind.orchard)));
      expect(Details(town).spaces.values, contains(Kind.field));
    },
  );
}
