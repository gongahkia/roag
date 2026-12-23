import 'package:flutter_test/flutter_test.dart';
import 'package:roag/celebrations.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/residents.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';
import 'package:roag/weather.dart';

void main() {
  late Terrain t;
  late Town town;
  late Residents residents;
  setUp(() {
    t = Terrain(36);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    t.elevation.fillRange(0, t.elevation.length, 0);
    t.props.clear();
    town = Town(t);
    residents = Residents(town);
  });

  Details settle() {
    town.now = 2.3;
    final d = Details(town);
    residents.sync(d, Growth(d, town.now).items, town.now);
    return d;
  }

  // a fountain square with three storeys on every side.
  void square([int storeys = 3]) {
    for (var j = 0; j < 3; j++) {
      for (var n = 0; n < storeys; n++) {
        town
          ..raise(10 + j, 9)
          ..raise(9, 10 + j)
          ..raise(13, 10 + j);
      }
    }
  }

  test('each season has one evening, moved a day only by wet weather', () {
    for (final seed in [1, 36, 99, 3793781010]) {
      final land = Landscape.forSeed(seed);
      var moved = 0;
      for (var s = 0; s < 12; s++) {
        final lantern = Moments.lanternDay(seed, s);
        expect(lantern ~/ 5, s);
        final day = Moments.festivalDay(seed, s, land);
        final sky = Weather(seed, lantern + .75, land);
        final wet = sky.rain + sky.fog + sky.snow >= .5;
        expect(day, wet ? lantern + 1 : lantern);
        if (wet) moved++;
      }
      expect(moved, lessThan(12));
    }
  });

  test('a square town gathers on the evening and goes home after', () {
    square();
    final d = settle();
    final fests = Celebrations(d);
    expect(fests.anchor, isNonNegative);
    final days = fests.days(4);
    expect(fests.at(days[0] + .5), isNull);
    expect(fests.at(days[0] - .3), isNull);
    final kinds = [for (final day in days) fests.at(day + .7)!.kind];
    expect(kinds, [
      Festival.blossomFair,
      Festival.musicNight,
      Festival.harvestFeast,
      Festival.bonfire,
    ]);
    final evening = days[3] + .7;
    var most = 0;
    final held = <String>{};
    for (var k = 0; k < 2500; k++) {
      residents.update(.1, .2, evening);
      final here = residents.people.where((p) => p.doing == Doing.celebrate);
      most = here.length > most ? here.length : most;
      for (final p in here) {
        if (p.holding != null) held.add(p.holding!);
        if (town.storeys.containsKey(t.index(p.x ~/ 12, (p.y - 1) ~/ 12))) {
          fail('danced inside a building');
        }
      }
    }
    expect(most, greaterThan(6));
    expect(most, lessThanOrEqualTo(16));
    expect(held, containsAll(['workshop-lute', 'workshop-harp']));
    for (var k = 0; k < 600; k++) {
      residents.update(.1, .2, days[3] + .9);
    }
    expect(residents.people.where((p) => p.doing == Doing.celebrate), isEmpty);
  });

  test('a small square waits until enough people live around it', () {
    square(1);
    final d = settle();
    expect(Celebrations(d).anchor, -1);
    town.raise(30, 30);
    for (var x = 30; x < 40; x += 2) {
      for (var n = 0; n < 3; n++) {
        town.raise(x, 20);
      }
    }
    expect(Celebrations(settle()).anchor, isNonNegative);
  });

  test('removing the square ends the gathering', () {
    square();
    final d = settle();
    final evening = Celebrations(d).days(1)[0] + .7;
    for (var k = 0; k < 1500; k++) {
      residents.update(.1, .2, evening);
    }
    expect(residents.people.any((p) => p.doing == Doing.celebrate), isTrue);
    for (var j = 0; j < 3; j++) {
      while (town.heightAt(13, 10 + j) > 0) {
        town.lower(13, 10 + j);
      }
    }
    town.now = 2.3;
    final after = Details(town);
    residents.sync(after, Growth(after, town.now).items, evening);
    // it moves to the nearest green instead, once people have walked over.
    expect(Celebrations(after).anchor, isNot(Celebrations(d).anchor));
    expect(residents.people.where((p) => p.doing == Doing.celebrate), isEmpty);
    expect(
      residents.people.where((p) => p.holding == 'workshop-lute'),
      isEmpty,
    );
  });
}
