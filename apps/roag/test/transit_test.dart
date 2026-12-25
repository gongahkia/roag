import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/residents.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';
import 'package:roag/transit.dart';
import 'package:roag/transit_art.dart';

void main() {
  void house(Town town, int x, int y, int high) {
    final t = town.terrain;
    if (!t.inside(x, y) || t.at(x, y).water) return;
    for (var k = 0; k < high; k++) {
      town.raise(x, y);
    }
  }

  // a town with long streets, two towers, and a hamlet some way off.
  Town spread(int seed, {int gap = 34, Landscape? land}) {
    final t = Terrain(seed, landscape: land ?? Landscape.temperate);
    final town = Town(t)..now = 0;
    for (var y = 40; y < 56; y += 4) {
      for (var x = 28; x < 60; x += 2) {
        house(town, x, y, 1 + (x + y) % 2);
      }
    }
    house(town, 30, 46, 5);
    house(town, 46, 46, 5);
    for (final (x, y) in const [(0, 0), (3, 0), (0, 3), (3, 3), (6, 1)]) {
      house(town, 60 + gap + x, 44 + y, 1);
    }
    return town..now = 20;
  }

  test('a far hamlet gets a railway that keeps off everything', () {
    var lines = 0;
    for (var seed = 1; seed <= 12; seed++) {
      final town = spread(seed), d = Details(town), line = d.railway;
      if (line == null) continue;
      lines++;
      final t = town.terrain, w = t.width;
      expect(line.cells.toSet().length, line.cells.length);
      for (var k = 0; k < line.cells.length; k++) {
        final c = line.cells[k];
        expect(town.storeys.containsKey(c), isFalse);
        expect(t.ground[c].water && t.ground[c] != Ground.river, isFalse);
        if (k == 0) continue;
        final p = line.cells[k - 1];
        expect((c % w - p % w).abs() + (c ~/ w - p ~/ w).abs(), 1);
      }
      expect(line.stations, hasLength(2));
      final again = Details(town).railway!;
      expect(again.cells, line.cells);
    }
    expect(lines, greaterThan(3));
  });

  test('small and lone towns stay without', () {
    final t = Terrain(3, landscape: Landscape.temperate), town = Town(t);
    for (var x = 40; x < 60; x += 2) {
      house(town, x, 40, 1);
    }
    final transit = Transit(Details(town));
    expect(transit.railway, isNull);
    expect(transit.tram, isNull);
    expect(transit.cables, isEmpty);
  });

  test('cars run smoothly, stay on their line and wait at both ends', () {
    final transit = Transit(Details(spread(1)));
    expect(transit.tram, isNotNull);
    expect(transit.cables, isNotEmpty);
    var still = 0, last = transit.tramAt(0).at;
    for (var c = 0.0; c < 200; c += .1) {
      final run = transit.tramAt(c);
      expect((run.at - last).abs(), lessThan(1.6));
      expect(run.at, inInclusiveRange(0, transit.tram!.length));
      if (!run.moving) still++;
      last = run.at;
      final (a, b) = transit.cabins(0, c);
      expect(a + b, closeTo(1, 1e-9));
      expect(a, inInclusiveRange(0, 1));
    }
    expect(still, greaterThan(50));
    // the way round a bend has no jumps.
    final bend = Track(const [0, 1, 2, 12, 22, 21], 10);
    var p = bend.at(0);
    for (var s = .5; s < bend.length; s += .5) {
      final n = bend.at(s);
      expect((n.x - p.x).abs() + (n.y - p.y).abs(), lessThan(1.2));
      p = n;
    }
  });

  test('people step aside for the tram, then back', () {
    final transit = Transit(Details(spread(1))), from = transit.tram!.at(0);
    final run = transit.tramAt(10);
    final x = from.x + run.at + Transit.tramLong / 2;
    expect(transit.aside(x, from.y, 10).abs(), greaterThan(4));
    expect(transit.aside(x + 60, from.y, 10), 0);
    expect(transit.aside(x, from.y + 30, 10), 0);
  });

  test('nobody is on the track where the train is', () {
    // a line laid straight through the streets, which the town itself avoids.
    final t = Terrain(36);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    t.props.clear();
    final town = Town(t)..now = 20;
    for (var y = 20; y < 62; y += 6) {
      for (var x = 20; x < 64; x += 3) {
        if (x != 41) house(town, x, y, 1);
      }
    }
    final d = Details(town);
    final line = Track([for (var y = 16; y < 66; y++) t.index(41, y)], t.width);
    d
      ..railway = line
      ..rails.addAll(line.cells);
    final transit = Transit(d);
    final crossings = line.cells.where(d.paths.containsKey);
    expect(crossings, isNotEmpty);
    for (final pace in const [.5, 1.0, 4.0]) {
      final r = Residents(town)
        ..sync(d, Growth(d, 20).items, 20)
        ..transit = transit
        ..pace = pace;
      const dt = 1 / 30;
      var on = 0, hit = 0;
      for (var c = 0.0; c < 400; c += dt) {
        r
          ..clock = c
          ..update(dt * pace, dt, 20.4);
        final at = transit.train(c).at;
        for (final (x, y, seen) in [
          for (final p in r.people) (p.x, p.y, p.alpha > 0),
          for (final a in r.animals)
            if (a.kind == Critter.cart || a.kind == Critter.cyclist)
              (a.x, a.y, a.alpha > 0),
        ]) {
          if (!seen) continue;
          final cell = t.index(x ~/ 12, (y - 1) ~/ 12);
          final k = transit.rails[cell];
          if (k == null) continue;
          on++;
          if ((k + 1) * 12 > at && k * 12 < at + Transit.cars * 12) hit++;
        }
      }
      expect(on, greaterThan(0), reason: 'someone crosses at $pace');
      expect(hit, 0, reason: 'at $pace, of $on');
    }
  });

  test('every piece draws in every land', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final atlas = await SpriteAtlas.load();
    final recorder = PictureRecorder(), canvas = Canvas(recorder);
    const cable = (x0: 0.0, y0: 0.0, x1: 200.0, y1: 10.0, a: 0, b: 1);
    for (final land in Landscape.values) {
      for (final snow in const [0.0, 1.0]) {
        drawStation(canvas, land, 0, 0, snow);
        drawCable(canvas, land, cable, (.3, .7), 1, snow);
        for (final mask in const [5, 10, 6, 12, 3, 9, 37, 42, 21]) {
          drawRail(canvas, atlas, 0, 0, mask, snow);
        }
      }
      drawTram(canvas, land, 0, 0, true);
      for (var car = 0; car < Transit.cars; car++) {
        for (final (dx, dy) in const [(1.0, 0.0), (-1.0, 0.0), (0.0, 1.0)]) {
          drawCoach(canvas, atlas, land, car, (x: 0, y: 0, dx: dx, dy: dy));
        }
      }
    }
    recorder.endRecording().dispose();
  });
}
