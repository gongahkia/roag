import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/land_life.dart';
import 'package:roag/seasonal_life.dart';
import 'package:roag/seasons.dart';
import 'package:roag/terrain.dart';
import 'package:roag/terrain_image.dart' show cellPixels;
import 'package:roag/town.dart';
import 'package:roag/weather.dart';

void main() {
  Town village(Landscape land) {
    final t = Terrain(36, landscape: land), town = Town(t)..now = 0;
    for (var y = 20; y < 76; y += 4) {
      for (var x = 30; x < 98; x += 4) {
        if (t.at(x, y) == Ground.meadow) town.raise(x, y);
      }
    }
    return town;
  }

  LandSites sites(Town town, double day) {
    town.now = day;
    final d = Details(town);
    return LandSites(town, d, Growth(d, day).items);
  }

  List<Visitor> at(
    Town town,
    double day, {
    double night = 0,
    double clock = 10,
    String sky = 'clear',
  }) => landLife(
    terrain: town.terrain,
    sites: sites(town, day),
    season: Seasons(day, town.terrain.landscape),
    sky: Weather.named(sky)!,
    night: night,
    clock: clock,
    day: day,
  );

  Set<String?> kinds(List<Visitor> v) => {
    for (final e in v)
      e.bee
          ? 'bee'
          : e.snowman != null
          ? 'snowman'
          : e.sprite,
  };

  test('each season brings its own life, and none of it lingers', () {
    final town = village(Landscape.temperate);
    final spring = kinds(at(town, 22.4)), summer = kinds(at(town, 27.4));
    final autumn = kinds(at(town, 32.4)), winter = kinds(at(town, 37.4));
    expect(spring, contains('bee'));
    expect(spring, contains('land-snail'));
    expect(summer.difference({'yard-llama'}), isEmpty);
    expect(autumn, contains('land-apple'));
    expect(winter, contains('snowman'));
    expect(winter.difference({'yard-llama', 'snowman'}), isEmpty);
    // bees stay in when it rains, and snails come out.
    final wet = at(town, 22.4, sky: 'rain'), dry = at(town, 22.4);
    int snails(List<Visitor> v) =>
        v.where((e) => e.sprite == 'land-snail').length;
    expect(kinds(wet), isNot(contains('bee')));
    expect(snails(wet), greaterThanOrEqualTo(snails(dry)));
    // the shy animals leave at night.
    expect(kinds(at(town, 27.4, night: 1)), isEmpty);
  });

  test('every landscape has its own animals away from the homes', () {
    final seen = <String?>{};
    for (final land in Landscape.values) {
      final town = village(land), t = town.terrain;
      final edge = <Visitor>[
        for (var k = 0; k < 6; k++)
          ...at(town, 7.1 + k / 3).where((v) => v.size == 12),
      ];
      expect(edge, isNotEmpty, reason: land.label);
      seen.add(edge.first.sprite);
      for (final v in edge) {
        final x = (v.x / cellPixels).floor(), y = (v.y / cellPixels).floor();
        for (final b in town.storeys.keys) {
          final dx = (b % t.width - x).abs(), dy = (b ~/ t.width - y).abs();
          expect(dx > 4 || dy > 4, isTrue, reason: 'keeps its distance');
        }
      }
    }
    expect(seen.length, 6);
  });

  test('building elsewhere moves nothing that is already there', () {
    final town = village(Landscape.temperate);
    final before = sites(town, 37.4);
    expect(before.snowmen, isNotEmpty);
    town.raise(30, 20);
    final w = town.terrain.width;
    bool away(int i) => (i % w - 30).abs() > 14 || (i ~/ w - 20).abs() > 14;
    final after = sites(town, 37.4);
    expect(after.snowmen.where(away), before.snowmen.where(away));
    expect(after.edge.where(away), before.edge.where(away));
  });
}
