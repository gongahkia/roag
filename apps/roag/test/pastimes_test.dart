import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/residents.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  // each land's two, and the day to look for them.
  const local = {
    Landscape.temperate: [(Share.bowls, 6), (Share.boats, 6)],
    Landscape.tundra: [(Share.iceFishing, 17), (Share.snowballs, 17)],
    Landscape.desert: [(Share.hawk, 6), (Share.pebbles, 6)],
    Landscape.mushroomForest: [(Share.soup, 6), (Share.jars, 6)],
    Landscape.crystalHighlands: [(Share.prism, 6), (Share.gems, 6)],
    Landscape.autumnWoodland: [(Share.leaves, 11), (Share.chestnuts, 11)],
    Landscape.tropicalCoast: [(Share.beachBall, 6), (Share.drums, 6)],
    Landscape.mistyMarsh: [(Share.punt, 6), (Share.frogRace, 6)],
    Landscape.terracedHills: [(Share.kites, 6), (Share.tea, 6)],
    Landscape.volcanicIsland: [(Share.spring, 6), (Share.warmGround, 6)],
  };
  const usual = {Share.picnic, Share.meal, Share.cards, Share.story};
  const bank = {Share.boats, Share.iceFishing, Share.punt, Share.spring};

  // a town on open ground beside a lake and a beach.
  (Town, Residents) settle(Landscape land) {
    final t = Terrain(36, landscape: land), w = t.width;
    for (var y = 20; y < 76; y++) {
      for (var x = 30; x < 98; x++) {
        final i = y * w + x;
        t.ground[i] = x >= 58 && x < 70 && y >= 40 && y < 45
            ? Ground.lake
            : y >= 70
            ? Ground.beach
            : Ground.meadow;
        t.propCells[i] = 0;
      }
    }
    final town = Town(t)..now = 0;
    for (var y = 26; y < 68; y += 6) {
      for (var x = 34; x < 94; x += 6) {
        if (t.at(x, y) == Ground.meadow) town.raise(x, y);
      }
    }
    town.now = 5;
    final d = Details(town);
    return (town, Residents(town)..sync(d, Growth(d, 5).items, 5));
  }

  test('every land has two of its own, and no two lands share one', () {
    expect(local.keys.toSet(), Landscape.values.toSet());
    final all = [
      for (final l in local.values)
        for (final (k, _) in l) k,
    ];
    expect(all.toSet().length, all.length);
    expect({...all, ...usual}, Share.values.toSet());
  });

  for (final MapEntry(key: land, value: own) in local.entries) {
    test('${land.name}: its pastimes happen, and everyone gets home dry', () {
      final (town, r) = settle(land);
      final t = town.terrain, seen = <Share>{};
      var moved = 0.0;
      for (var k = 0; k < 1500 * 8; k++) {
        final day = own.first.$2 + k / 1500 % 1;
        r.update(.1, .1, day);
        for (final o in r.tables) {
          if (o.seated < 2) continue;
          seen.add(o.kind);
          expect(
            t.ground[o.cell].water,
            bank.contains(o.kind),
            reason: '${o.kind} at ${t.ground[o.cell]}',
          );
          if (o.kind == Share.beachBall) {
            expect(t.ground[o.cell], Ground.beach);
          }
        }
        for (final p in r.people) {
          moved = p.dx.abs() + p.dy.abs() + p.hop + moved;
          // nobody is left out of place once they are done.
          if (p.table == null) {
            expect((p.dx, p.dy, p.hop, p.sink), (0, 0, 0, 0));
          }
          final cell = t.index(p.x ~/ 12, (p.y - 1) ~/ 12);
          if (p.table != null) expect(t.ground[cell].water, isFalse);
        }
        if (seen.containsAll([for (final (s, _) in own) s])) {
          if (seen.intersection(usual).isNotEmpty || own.first.$2 == 17) break;
        }
      }
      for (final (s, _) in own) {
        expect(seen, contains(s));
      }
      expect(seen.difference(usual), {for (final (s, _) in own) s});
      expect(moved, isNonNegative);
    });
  }

  test('a punt and a bath end back at the bank, whatever the weather', () {
    for (final (land, kind) in [
      (Landscape.mistyMarsh, Share.punt),
      (Landscape.volcanicIsland, Share.spring),
    ]) {
      final (_, r) = settle(land);
      Table? o;
      for (var k = 0; k < 40000 && o == null; k++) {
        r.update(.1, .1, 6.2 + k % 4500 / 15000);
        o = r.tables
            .where((o) => o.kind == kind && o.age > 6 && o.guests.length > 1)
            .firstOrNull;
      }
      expect(o, isNotNull);
      final who = o!.guests.first;
      expect(who.dx.abs() + who.dy.abs(), greaterThan(4));
      if (kind == Share.spring) expect(who.sink, 5);
      r.wet = 1; // it rains: they finish first, and do not jump back.
      var x = who.x + who.dx, y = who.y + who.dy;
      for (var k = 0; k < 600 && who.table == o; k++) {
        r.update(.1, .1, 6.4);
        final nx = who.x + who.dx, ny = who.y + who.dy;
        expect((nx - x).abs() + (ny - y).abs(), lessThan(4));
        (x, y) = (nx, ny);
      }
      expect(who.table, isNull);
      expect(r.tables.where((o) => o.kind == kind && o.seated > 0), isEmpty);
    }
  });

  test('the ball and the jump always have someone to go to', () {
    final (_, r) = settle(Landscape.tropicalCoast);
    var throws = 0;
    for (var k = 0; k < 20000 && throws < 200; k++) {
      r.update(.1, .1, 6.2 + k % 4500 / 15000);
      for (final o in r.tables) {
        if (o.toss case (final a, final b, final u)?) {
          expect(a, isNot(b));
          expect([a, b], everyElement(lessThan(o.guests.length)));
          expect(u, inInclusiveRange(0, 1));
          if (o.kind == Share.beachBall) throws++;
        }
      }
    }
    expect(throws, 200);
  });
}
