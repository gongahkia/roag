import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/celebrations.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/markets.dart';
import 'package:roag/weather.dart';
import 'package:roag/residents.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

// a street of houses with a gap between them, and a fountain square beyond.
Town street(Landscape land) {
  final t = Terrain(36, landscape: land);
  t.ground.fillRange(0, t.ground.length, Ground.meadow);
  t.elevation.fillRange(0, t.elevation.length, 0);
  t.props.clear();
  t.propCells.fillRange(0, t.propCells.length, 0);
  final town = Town(t);
  for (var x = 14; x < 34; x += 3) {
    for (var n = 0; n < 3; n++) {
      town
        ..raise(x, 20)
        ..raise(x, 26);
    }
  }
  for (var j = 0; j < 3; j++) {
    for (var n = 0; n < 3; n++) {
      town
        ..raise(10 + j, 9)
        ..raise(9, 10 + j)
        ..raise(13, 10 + j);
    }
  }
  return town..now = 2.3;
}

void main() {
  test('every landscape has a night of its own, apart from the season\'s', () {
    for (final land in Landscape.values) {
      expect(localFestivals, contains(land));
      var held = 0;
      for (final seed in [1, 36, 99, 3793781010]) {
        for (var s = 0; s < 12; s++) {
          final day = Celebrations.localDay(seed, s, land);
          if (day == null) continue;
          held++;
          expect(day ~/ 5, s);
          expect(
            (day - Moments.festivalDay(seed, s, land)).abs(),
            greaterThanOrEqualTo(2),
          );
        }
      }
      expect(held, greaterThan(16), reason: land.name); // of 48
    }
  });

  test('most places fill before the evening is over', () {
    final town = street(Landscape.temperate), t = town.terrain;
    final day = Celebrations.localDay(t.seed, 1, t.landscape)!;
    town.now = day + .4;
    final d = Details(town), r = Residents(town);
    r.sync(d, Growth(d, day + .4).items, day + .4);
    for (var k = 0; k < 270; k++) {
      r.update(.2, .2, day + .4 + k * .2 / 150);
    }
    final places = r.celebrations!.places;
    final here = r.people.where((p) => p.doing == Doing.celebrate).length;
    expect(here, greaterThan(math.min(places, r.people.length * 2 / 3) * .6));
  });

  test('markets are dry, apart, and at most two a season', () {
    for (final land in Landscape.values) {
      var count = 0;
      for (final seed in [1, 36, 99, 3793781010]) {
        for (var s = 0; s < 12; s++) {
          final days = Markets.days(seed, s, land);
          count += days.length;
          expect(days.length, lessThanOrEqualTo(2));
          expect(days.every((d) => d ~/ 5 == s && d > 0), isTrue);
          if (days.length == 2) expect(days[1] - days[0], greaterThan(1));
          expect(days, isNot(contains(Celebrations.localDay(seed, s, land))));
          expect(days, isNot(contains(Moments.festivalDay(seed, s, land))));
        }
      }
      expect(count, greaterThan(40), reason: land.name); // of 96
    }
  });

  test('stalls stand clear of the road and houses, and people come', () {
    final town = street(Landscape.temperate), t = town.terrain;
    final d = Details(town), r = Residents(town);
    r.sync(d, Growth(d, town.now).items, town.now);
    final m = r.markets!;
    expect(m.stands.length, greaterThanOrEqualTo(3));
    for (final (k, s) in m.stands.indexed) {
      expect(town.storeys.containsKey(s.cell), isFalse);
      expect(d.paths.containsKey(s.cell), isFalse);
      expect(d.paths.containsKey(m.buyers[k]), isTrue);
      expect(s.goods, hasLength(2));
    }
    final day = [
      for (var s = 0; s < 8; s++) ...Markets.days(t.seed, s, t.landscape),
    ].first;
    expect(m.at(day + .1), 0);
    expect(m.at(day + .28), 1);
    expect(m.at(day + .5), 0);
    var sellers = 0, shoppers = 0;
    int doing(Doing x) => r.people.where((p) => p.doing == x).length;
    for (var k = 0; k < 1500; k++) {
      r.update(.1, .2, day + .28);
      if (doing(Doing.sell) > sellers) sellers = doing(Doing.sell);
      if (doing(Doing.shop) > shoppers) shoppers = doing(Doing.shop);
    }
    expect(sellers, m.stands.length);
    expect(shoppers, greaterThan(1));
    r.update(.1, .2, day + .5);
    expect(doing(Doing.sell) + doing(Doing.shop), 0); // packed up
  });

  test('larger towns hold larger gatherings, with stalls and lanterns', () {
    final town = street(Landscape.tropicalCoast), t = town.terrain;
    final d = Details(town), c = Celebrations(d);
    expect(c.anchor, isNonNegative);
    expect(c.places, 24);
    for (final s in c.stands) {
      expect(town.storeys.containsKey(s.cell), isFalse);
      expect(d.paths.containsKey(s.cell), isFalse);
    }
    for (final g in c.garlands) {
      expect(g.to - g.from, greaterThanOrEqualTo(2));
      for (var x = g.from; x <= g.to; x++) {
        expect(d.paths.containsKey(t.index(x, g.y)), isTrue);
      }
    }
    final day = [
      for (var s = 0; s < 8; s++) ?Celebrations.localDay(36, s, t.landscape),
    ].first;
    expect(c.at(day + .7)!.kind, Festival.pearlNight);
    expect(c.at(day + .4), isNull);
  });
}
