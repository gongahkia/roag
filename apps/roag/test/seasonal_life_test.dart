import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/residents.dart';
import 'package:roag/seasonal_life.dart';
import 'package:roag/seasons.dart';
import 'package:roag/terrain.dart';
import 'package:roag/terrain_image.dart' show cellPixels;
import 'package:roag/town.dart';
import 'package:roag/weather.dart';

void main() {
  test('skaters in winter, dragonflies in summer, by water near homes', () {
    final t = Terrain(1);
    final town = Town(t)..now = 0;
    // homes around the lake at (40, 69).
    for (var y = 60; y <= 78; y += 3) {
      for (var x = 28; x <= 52; x += 3) {
        if (town.buildable(x, y) && !t.at(x, y).water) {
          town
            ..raise(x, y)
            ..raise(x, y);
        }
      }
    }
    town.now = 3;
    final d = Details(town);
    final r = Residents(town)..sync(d, Growth(d, 3).items, 3);
    expect(r.pond, isNotEmpty);
    expect(r.people, isNotEmpty);
    List<Visitor> at(double day, {double night = 0, double clock = 10}) =>
        seasonalLife(
          terrain: t,
          pond: r.pond,
          people: r.people,
          season: Seasons(day, t.landscape),
          sky: Weather.named('clear') ?? Weather(1, day),
          night: night,
          clock: clock,
          day: day,
        );
    int cell(Visitor v) =>
        t.index((v.x / cellPixels).floor(), (v.y / cellPixels).floor());

    expect(at(2.4), isEmpty); // spring: the ducklings are drawn with ducks
    final summer = at(7.4);
    expect(summer, isNotEmpty);
    for (final v in summer) {
      expect(v.skater, isNull);
      // over or right beside the water they belong to.
      final x = (v.x / cellPixels).floor(), y = (v.y / cellPixels).floor();
      var wet = false;
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          if (t.at(x + dx, y + dy).water) wet = true;
        }
      }
      expect(wet, isTrue);
    }
    final winter = at(17.4);
    expect(winter, isNotEmpty);
    expect(winter.length, lessThanOrEqualTo(3));
    for (final v in winter) {
      expect(v.skater, isNotNull);
      expect(t.ground[cell(v)], Ground.lake); // on the ice
    }
    expect(at(17.4, night: .9), isEmpty); // all indoors after dark
    // they move with the clock.
    expect(at(17.4, clock: 11).first.x, isNot(winter.first.x));
  });
}
