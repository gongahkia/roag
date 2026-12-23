import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/harbour.dart';
import 'package:roag/harbour_art.dart';
import 'package:roag/residents.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // meadow, four rows of sand, four of shallows, then open sea.
  Town shore(Landscape land) {
    final t = Terrain(36, landscape: land);
    for (var i = 0; i < t.ground.length; i++) {
      t.ground[i] = switch (i ~/ t.width) {
        < 20 => Ground.meadow,
        < 24 => Ground.beach,
        < 28 => Ground.shallows,
        _ => Ground.deep,
      };
    }
    t.props.clear();
    t.propCells.fillRange(0, t.propCells.length, 0);
    t.elevation.fillRange(0, t.elevation.length, 0);
    final town = Town(t);
    for (var x = 10; x < 40; x += 2) {
      town
        ..raise(x, 17)
        ..raise(x, 13);
    }
    return town..now = 6.3;
  }

  test('people swim off the beach; whales keep to the open sea', () {
    final town = shore(Landscape.tropicalCoast), t = town.terrain;
    final h = Harbour(Details(town));
    expect(h.swims, hasLength(greaterThan(2)));
    for (final i in h.swims) {
      expect(t.ground[i], Ground.shallows);
      expect(h.trips.any((v) => v.cells.contains(i)), isFalse);
    }
    expect(h.whales, isNotEmpty);
    for (final i in h.whales) {
      expect(t.ground[i], Ground.deep);
      expect(h.waters.contains(i), isFalse); // not beside the homes
    }
    expect(Harbour(Details(shore(Landscape.tundra))).swims, isEmpty);
  });

  test('beach days need warmth, daylight and a fine sky', () {
    double beach(
      Landscape land,
      double day, {
      double wet = 0,
      double fine = 1,
    }) {
      final town = shore(land), d = Details(town);
      final r = Residents(town)
        ..wet = wet
        ..fine = fine
        ..sync(d, Growth(d, town.now).items, day);
      return r.beach;
    }

    expect(beach(Landscape.tropicalCoast, 16.35), 1); // even in winter
    expect(beach(Landscape.temperate, 7.35), 1);
    expect(beach(Landscape.temperate, 16.35), 0);
    expect(beach(Landscape.tundra, 7.35), 0);
    expect(beach(Landscape.temperate, 7.8), 0);
    expect(beach(Landscape.temperate, 7.35, wet: 1), 0);
    expect(beach(Landscape.temperate, 7.35, fine: 0), 0);
  });

  test('a few people bask on the sand, and leave when it rains', () {
    final town = shore(Landscape.tropicalCoast), t = town.terrain;
    final d = Details(town);
    final r = Residents(town)
      ..fine = 1
      ..sync(d, Growth(d, town.now).items, town.now);
    var most = 0;
    for (var k = 0; k < 3000; k++) {
      r.update(.1, .2, 6.2 + k * .0001);
      final out = r.people.where((p) => p.doing == Doing.bask).toList();
      if (out.length > most) most = out.length;
      for (final p in out) {
        expect(t.at(p.x ~/ 12, (p.y - 1) ~/ 12), Ground.beach);
      }
    }
    expect(most, greaterThan(0));
    r
      ..wet = 1
      ..update(.1, .2, 6.5);
    expect(r.people.where((p) => p.doing == Doing.bask), isEmpty);
  });

  test('the sea draws at any time and in any weather', () async {
    final atlas = await SpriteAtlas.load();
    addTearDown(atlas.image.dispose);
    final h = Harbour(Details(shore(Landscape.temperate)));
    for (var clock = 0.0; clock < 240; clock += 7) {
      final recorder = PictureRecorder();
      h.draw(
        Canvas(recorder),
        atlas,
        const Rect.fromLTWH(0, 0, 2000, 2000),
        const {},
        6.3,
        clock,
        clock % 2,
        0,
        beach: clock % 3 / 3,
      );
      recorder.endRecording().dispose();
    }
  });
}
