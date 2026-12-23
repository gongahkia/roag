import 'package:flutter_test/flutter_test.dart';
import 'package:roag/seasons.dart';
import 'package:roag/snow.dart';
import 'package:roag/terrain.dart';
import 'package:roag/weather.dart';

void main() {
  test('the year starts in full spring and turns every five days', () {
    expect(Seasons(.1).spring, 1);
    expect(Seasons(.1).label, 'Spring, day 1');
    expect(Seasons(7.2).label, 'Summer, day 3');
    expect(Seasons(12).index, 2);
    expect(Seasons(17).index, 3);
    expect(Seasons(21).index, 0); // spring again
    for (final d in [0.0, 5.1, 5.3, 9.9, 15.2, 19.9, 20.2, 33.3]) {
      final w = Seasons(d).weights;
      expect(w.reduce((a, b) => a + b), closeTo(1, 1e-9), reason: 'day $d');
    }
    // blending: early summer is still partly spring.
    expect(Seasons(5.2).spring, greaterThan(0));
    expect(Seasons(5.2).weights[1], greaterThan(0));
  });

  test('snow builds through early winter and melts in early spring', () {
    expect(Seasons(12).snow, 0);
    expect(Seasons(15.3).snow, inExclusiveRange(0, 1));
    expect(Seasons(16.5).snow, 1);
    expect(Seasons(20.1).snow, greaterThan(0));
    expect(Seasons(20.6).snow, 0);
  });

  test('plants change with the seasons', () {
    final spring = PlantLook(Seasons(2), 1), autumn = PlantLook(Seasons(12), 1);
    final winter = PlantLook(Seasons(17), 1);
    expect(winter('oak', 5)!.$1, 'oak-winter');
    expect(spring('oak', 5)!.$1, 'oak');
    expect(autumn('oak', 5)!.$2, isNot(same(spring('spruce', 5)!.$2)));
    var hidden = 0;
    for (var k = 0; k < 50; k++) {
      if (winter('habitat-red-flower', k) == null) hidden++;
    }
    expect(hidden, greaterThan(25));
  });

  test('regional planting keeps wild shrubs and winter dormancy separate', () {
    const shrub = 'habitat-rounded-shrub';
    for (final land in Landscape.values) {
      final look = PlantLook(Seasons(17, land), 36);
      expect(look(shrub, 5)!.$1, shrub);
      expect(look.garden(shrub, 5)!.$1, switch (land) {
        Landscape.temperate ||
        Landscape.terracedHills ||
        Landscape.autumnWoodland => shrub,
        Landscape.tropicalCoast ||
        Landscape.volcanicIsland => 'habitat-broad-leaf',
        Landscape.mistyMarsh => 'shore-cane',
        Landscape.tundra => 'polar-pines',
        Landscape.desert => 'wild-cactus',
        Landscape.mushroomForest => 'mushroom',
        Landscape.crystalHighlands => 'wild-crystal',
      });
      expect(
        look.garden('season-flowers', 5) == null,
        land == Landscape.tundra ||
            land == Landscape.temperate ||
            land == Landscape.mistyMarsh ||
            land == Landscape.terracedHills ||
            land == Landscape.autumnWoodland,
      );
    }
  });

  test('weather starts fair, repeats by seed, and never rains in winter', () {
    expect(Weather(9, .1).name, 'clear');
    final kinds = <String>{};
    for (var slot = 1; slot < 200; slot++) {
      final day = slot / 2 + .3;
      final a = Weather(9, day), b = Weather(9, day);
      expect(a.name, b.name);
      kinds.add(a.name);
      if (Seasons(day).index == 3) expect(a.rain, 0);
    }
    expect(kinds, containsAll(['clear', 'cloudy', 'rain', 'fog', 'snow']));
  });

  test('snow cover grows with the level; ice only on still water', () {
    final t = Terrain(36);
    int covered(double level) {
      final px = paintSnow(t, level);
      var n = 0;
      for (var k = 3; k < px.length; k += 4) {
        if (px[k] > 0) n++;
      }
      return n;
    }

    expect(covered(0), 0);
    expect(covered(1), greaterThan(covered(.5)));
    final px = paintSnow(t, 1), w = t.width * snowRes;
    for (var y = 0; y < t.height; y++) {
      for (var x = 0; x < t.width; x++) {
        if (t.at(x, y) != Ground.deep) continue;
        // the middle of a deep-sea cell never freezes.
        final o = ((y * snowRes + 2) * w + x * snowRes + 2) * 4;
        final neighbours = [
          for (final (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)])
            t.inside(x + dx, y + dy) ? t.at(x + dx, y + dy) : Ground.deep,
        ];
        if (neighbours.every((g) => g == Ground.deep)) expect(px[o + 3], 0);
      }
    }
  });
}
