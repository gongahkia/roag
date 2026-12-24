import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/landmarks.dart';
import 'package:roag/residents.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  final t = Terrain(36);
  late Town town;
  late Residents residents;
  setUp(() {
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    t.elevation.fillRange(0, t.elevation.length, 0);
    town = Town(t);
    residents = Residents(town);
  });

  Details settle() {
    town.now = 2.3;
    final d = Details(town);
    residents.sync(d, Growth(d, town.now).items, town.now);
    return d;
  }

  int cell(double x, double y) => t.index(x ~/ 12, (y - 1) ~/ 12);

  test('walkers carry baskets and crates to accessible frontages', () {
    for (var x = 10; x < 13; x++) {
      town.raise(x, 12);
      t.ground[t.index(x, 11)] = Ground.deep;
    }
    town
      ..raise(16, 12)
      ..raise(17, 12)
      ..raise(18, 12)
      ..raise(16, 13)
      ..raise(18, 13);
    final d = settle();
    expect(
      d.layout.landmarks.values,
      containsAll([Landmark.warehouse, Landmark.market]),
    );
    final seen = <Doing>{}, carried = <String>{};
    // long enough that chance can't leave a crate at the door (30).
    for (var k = 0; k < 12000; k++) {
      residents.update(.1, .2);
      final occupied = <int>{};
      for (final p in residents.people) {
        final i = cell(p.x, p.y);
        if (d.obstacles.contains(i)) fail('stood inside a fitting');
        if (p.doing == Doing.walk && p.holding != null) carried.add(p.holding!);
        if (p.doing != Doing.trade && p.doing != Doing.haul) continue;
        if (!occupied.add(i)) fail('two visits to the same spot');
        if (!seen.add(p.doing)) continue;
        if (p.doing == Doing.haul) {
          expect(p.holding, 'ferry-crate');
          expect(d.layout.landmarks[i - t.width], Landmark.warehouse);
        } else {
          expect(p.holding, 'market-basket');
          expect(
            d.layout.landmarks[i - t.width] == Landmark.market ||
                [
                  i - 1,
                  i + 1,
                  i - t.width,
                ].any((j) => d.spaces[j] == Kind.stall),
            isTrue,
          );
        }
      }
    }
    expect(seen, containsAll([Doing.trade, Doing.haul]));
    expect(carried, containsAll(['market-basket', 'ferry-crate']));
    for (var x = 10; x < 13; x++) {
      town.lower(x, 12);
    }
    settle();
    expect(residents.people.where((p) => p.holding == 'ferry-crate'), isEmpty);
  });

  void row(int x, int y, String heights) {
    for (var k = 0; k < heights.length; k++) {
      for (var n = 0; n < int.parse(heights[k]); n++) {
        town.raise(x + k, y);
      }
    }
  }

  // outings already under way may finish first.
  Set<String> watch(double day, [int steps = 3000, int settle = 0]) {
    final props = <String>{};
    for (var k = 0; k < steps; k++) {
      residents.update(.1, .2, day);
      if (k < settle) continue;
      for (final p in residents.people) {
        if (p.doing == Doing.share) continue; // picnics bring their own
        if (p.beside != null) props.add(p.beside!);
        if (p.holding != null) props.add(p.holding!);
      }
    }
    return props;
  }

  test('a craft street hammers at the forge and carries logs by day', () {
    row(6, 4, '131');
    row(7, 7, '1');
    row(9, 7, '1');
    settle();
    final props = watch(2.3);
    expect(props, containsAll(['workshop-anvil', 'works-logs']));
    for (final p in residents.people.where((p) => p.beside != null)) {
      if (p.beside == 'easel') continue; // a painter passing the time
      expect(p.doing, Doing.work);
    }
    // nothing set down or carried for the forge after dark.
    expect(watch(2.8, 1200, 600), isNot(contains('workshop-anvil')));
  });

  test('outings keep to their part of the day', () {
    row(6, 4, '121'); // a bakery makes a market street
    row(7, 7, '1');
    row(9, 7, '1');
    settle();
    expect(watch(2.15), contains('workshop-bread'));
    expect(watch(2.5, 3000, 600), isNot(contains('workshop-bread')));
  });

  test('desert towns head indoors at midday', () {
    for (var x = 4; x < 20; x += 2) {
      row(x, 10, '3');
    }
    settle();
    int indoors(double day) {
      var n = 0;
      for (var k = 0; k < 900; k++) {
        residents.update(.1, .2, day);
        n += residents.people.where((p) => p.doing == Doing.inside).length;
      }
      return n;
    }

    final temperate = indoors(2.38);
    final desert = Terrain(36, landscape: Landscape.desert);
    desert.ground.fillRange(0, desert.ground.length, Ground.meadow);
    desert.elevation.fillRange(0, desert.elevation.length, 0);
    town = Town(desert);
    residents = Residents(town);
    for (var x = 4; x < 20; x += 2) {
      row(x, 10, '3');
    }
    town.now = 2.3;
    final d = Details(town);
    residents.sync(d, Growth(d, town.now).items, town.now);
    expect(indoors(2.38), greaterThan(temperate * 1.5));
  });

  void land(Landscape kind) {
    final t = Terrain(36, landscape: kind);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    t.elevation.fillRange(0, t.elevation.length, 0);
    t.props
      ..clear()
      ..add(const Prop(12, 14, 'wild-crystal', 0, 0, scale: 2));
    town = Town(t);
    residents = Residents(town);
    for (var x = 4; x < 20; x += 2) {
      row(x, 10, '1');
    }
    settle();
  }

  test('tundra fires at dusk, crystal polishing by day', () {
    land(Landscape.tundra);
    expect(watch(2.6), contains('works-hearth'));
    expect(watch(2.3, 1200, 600), isNot(contains('works-hearth')));
    land(Landscape.crystalHighlands);
    expect(watch(2.3), contains('winter-sparkles'));
  });

  test('people stop on opposite sides of the fountain and face it', () {
    for (var j = 0; j < 3; j++) {
      town
        ..raise(10 + j, 9)
        ..raise(9, 10 + j)
        ..raise(13, 10 + j);
    }
    final d = settle();
    final fountain = t.index(11, 11);
    expect(d.obstacles, contains(fountain));
    final sides = <int>{};
    for (var k = 0; k < 1200; k++) {
      residents.update(.1, .2);
      for (final p in residents.people.where((p) => p.doing == Doing.meet)) {
        final dx = fountain - cell(p.x, p.y);
        if (dx.abs() == 1 && p.facing == dx) sides.add(dx);
      }
    }
    expect(sides, containsAll([-1, 1]));
  });

  test('field visits stop when the crops are covered or removed', () {
    town
      ..raise(14, 12)
      ..raise(14, 12);
    final d = settle();
    final p = residents.people.where((p) => !p.child).single;
    void reachField() {
      for (var k = 0; k < 1500 && p.doing != Doing.farm; k++) {
        residents.update(.1, .2, 2.3);
      }
      expect(p.doing, Doing.farm);
      expect(p.pitchfork, isTrue);
      expect(d.spaces[cell(p.x, p.y)], Kind.field);
    }

    reachField();
    residents.update(.1, .2, 16.3);
    expect(p.pitchfork, isFalse);
    reachField();
    town.lower(14, 12);
    expect(settle().spaces.values, isNot(contains(Kind.field)));
    expect(p.pitchfork, isFalse);
    expect(p.route, isEmpty);
  });

  test(
    'rabbits hop on land and crabs keep to clear beach even after edits',
    () {
      for (var x = 0; x < t.width; x++) {
        t.ground[t.index(x, 10)] = Ground.beach;
      }
      town
        ..raise(10, 12)
        ..raise(16, 12)
        ..raise(17, 12);
      final d = settle();
      final wild = residents.animals
          .where((a) => a.kind == Critter.rabbit || a.kind == Critter.crab)
          .toList();
      expect(
        wild.map((a) => a.kind),
        containsAll([Critter.rabbit, Critter.crab]),
      );
      expect(wild.where((a) => a.kind == Critter.crab).length, greaterThan(1));
      var hopping = false;
      final moved = <Critter>{};
      for (var k = 0; k < 300; k++) {
        residents.update(.05, .1);
        final targets = <int>{};
        for (final a in wild) {
          if (!targets.add(cell(a.tx, a.ty))) fail('shared destination');
          final i = cell(a.x, a.y);
          if (i != a.cell) moved.add(a.kind);
          if (a.kind == Critter.rabbit && a.hop > 0) hopping = true;
          if (town.storeys.containsKey(i) || d.clears(i)) fail('in town');
          if ((a.kind == Critter.crab) != (t.ground[i] == Ground.beach)) {
            fail('wrong habitat');
          }
        }
      }
      expect(moved, containsAll([Critter.rabbit, Critter.crab]));
      expect(hopping, isTrue);
      final target = wild.first;
      final i = cell(target.tx, target.ty);
      town.raise(i % t.width, i ~/ t.width);
      settle();
      expect(target.gone, isTrue);
      residents.update(0, 1);
      expect(residents.animals, isNot(contains(target)));
    },
  );

  test('pause holds outings and hops, butterflies follow light and season', () {
    town
      ..raise(14, 12)
      ..raise(14, 12);
    settle();
    for (var i = 0; i < 25; i++) {
      residents.update(.1, 1, 2.3);
    }
    final butterfly = residents.animals.firstWhere(
      (a) => a.kind == Critter.butterfly,
    );
    expect(butterfly.alpha, 1);
    final p = residents.people.where((p) => !p.child).single;
    List<Record> snapshot() => [
      (p.x, p.y, p.wait, p.doing, p.holding),
      for (final a in residents.animals) (a.x, a.y, a.tx, a.ty, a.hop, a.wait),
    ];
    final before = snapshot();
    for (var i = 0; i < 10; i++) {
      residents.update(0, 1, 2.3);
    }
    expect(snapshot(), before);
    for (final day in [2.9, 12.3, 16.3]) {
      residents.update(.05, 1, day);
      expect(butterfly.alpha, 0);
    }
    residents.update(.05, 1, 6.3);
    expect(butterfly.alpha, 1);
  });
}
