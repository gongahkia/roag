import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/daylight.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/residents.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  test('white light by day, a dark blue night, lights only after dusk', () {
    expect(Daylight(3.3).tint, const Color(0xffffffff));
    expect(Daylight(3.3).night, 0);
    expect(Daylight(3.9).night, 1);
    final n = Daylight(3.9).tint;
    expect(n.b, greaterThan(n.r));
    expect(n.r, lessThan(.6));
    expect(Daylight(3.3).sun.$3, 1);
    expect(Daylight(3.9).sun.$3, 0);
    // shadows fall west in the morning and east in the evening.
    expect(Daylight(3.15).sun.$1, lessThan(0));
    expect(Daylight(3.6).sun.$1, greaterThan(0));
  });

  test('each landscape has its own twilight and the same daylight hours', () {
    for (final f in [.05, .7, .85]) {
      final colours = {for (final l in Landscape.values) Daylight(f, l).tint};
      expect(colours, hasLength(Landscape.values.length));
    }
    for (final land in Landscape.values) {
      expect(Daylight(.35, land).tint, const Color(0xffffffff));
      expect(Daylight(1, land).tint, Daylight(.99, land).tint);
      for (final f in [.05, .1, .65, .7, .75, .8]) {
        final before = Daylight(f - .00001, land);
        final after = Daylight(f + .00001, land);
        expect(before.night, Daylight(f - .00001).night);
        for (final (a, b) in [
          (before.tint.r, after.tint.r),
          (before.tint.g, after.tint.g),
          (before.tint.b, after.tint.b),
        ]) {
          expect(a, closeTo(b, .001));
        }
      }
    }
  });

  test('windows light up in the evening and go dark by morning', () {
    var evening = 0, midnight = 0, noon = 0;
    for (var k = 0; k < 400; k++) {
      if (Daylight.windowLit(7, k, .8)) evening++;
      if (Daylight.windowLit(7, k, .99)) midnight++;
      if (Daylight.windowLit(7, k, .4)) noon++;
    }
    expect(noon, 0);
    expect(evening, 400);
    expect(midnight, inInclusiveRange(1, 399)); // some have gone to bed
  });

  test('most residents are home at night', () {
    final terrain = Terrain(36), w = terrain.width;
    final town = Town(terrain);
    var built = 0;
    for (var y = 20; y < terrain.height - 20 && built < 30; y += 3) {
      for (var x = 20; x < w - 20 && built < 30; x += 2) {
        if (terrain.at(x, y) == Ground.meadow &&
            terrain.at(x, y + 1) == Ground.meadow &&
            town.raise(x, y)) {
          built++;
        }
      }
    }
    town.now = 2.85; // night
    final details = Details(town);
    final r = Residents(town)..sync(details, Growth(details, 2.85).items, 2.85);
    for (var k = 0; k < 3000; k++) {
      r.update(.05, .1, 2.85);
    }
    final out = r.people.where((p) => p.doing != Doing.inside).length;
    expect(r.people, isNotEmpty);
    expect(out, lessThan(r.people.length * .3));
  });
}
