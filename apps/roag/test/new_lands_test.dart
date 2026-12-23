import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/seasons.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/terrain_image.dart';
import 'package:roag/town.dart';
import 'package:roag/town_name.dart';
import 'package:roag/weather.dart';

const lands = {
  Landscape.mistyMarsh: ['Mistmere', 'Heron Marsh', 'Fenwick'],
  Landscape.terracedHills: ['Kettle Isle', 'Moss'],
  Landscape.volcanicIsland: ['Ember Isle', 'Obsidian', 'Crane Hill'],
};

// marsh, terraced hills and volcanic island (25d-25f).
void main() {
  test('some names open each new land, and the start can be built on', () {
    final frames = SpriteAtlas.parseFrames(
      File('assets/sprites/atlas.json').readAsStringSync(),
    );
    for (final MapEntry(key: land, value: names) in lands.entries) {
      final share = [
        for (var i = 0; i < 1200; i++)
          if (Landscape.forSeed(townSeed('Town $i')) == land) i,
      ];
      expect(share.length, inInclusiveRange(80, 170), reason: land.name);
      for (final name in names) {
        final t = Terrain(townSeed(name));
        expect(t.landscape, land, reason: name);
        expect(t.ground, Terrain(t.seed).ground);
        final town = Town(t);
        var open = 0;
        for (var y = 42; y < 55; y++) {
          for (var x = 58; x < 71; x++) {
            if (town.raise(x, y)) open++;
          }
        }
        expect(open, greaterThan(90), reason: name);
        final plants = t.props.map((p) => p.sprite).toSet();
        expect(plants.difference(frames.keys.toSet()), isEmpty);
      }
    }
  });

  test('pools, terraces and hot springs shape the new lands', () {
    final masks = parseMasks(
      File('assets/sprites/atlas.json').readAsStringSync(),
    );
    for (final seed in [36, 41, 77, 1234]) {
      final marsh = Terrain(seed, landscape: Landscape.mistyMarsh);
      final wet = marsh.count(Ground.lake) + marsh.count(Ground.wetland);
      expect(wet, greaterThan(marsh.ground.length * .25), reason: '$seed');
      final island = Terrain(seed, landscape: Landscape.volcanicIsland);
      expect(island.coastal, isTrue);
      expect(island.count(Ground.lake), greaterThan(60), reason: '$seed');
      expect(island.count(Ground.rock), greaterThan(200), reason: '$seed');
      expect(island.props.where((p) => p.scale > 1), isNotEmpty);
    }
    // the terraces are only painted, so nothing about building changes.
    final hills = Terrain(
      36,
      width: 40,
      height: 30,
      landscape: Landscape.terracedHills,
    );
    final rows = paintTerrain(hills, masks);
    // flooded fields are far bluer than the grass around them.
    var fields = 0;
    for (var k = 0; k < rows.length; k += 4) {
      if (rows[k + 2] > rows[k] && rows[k + 1] > 170) fields++;
    }
    expect(rows, paintTerrain(hills, masks));
    expect(fields, greaterThan(rows.length ~/ 4 ~/ 100));
  });

  test('marsh and hills have snowy winters; the island stays green', () {
    for (final (land, snowy) in const [
      (Landscape.mistyMarsh, true),
      (Landscape.terracedHills, true),
      (Landscape.volcanicIsland, false),
    ]) {
      expect(Seasons(17, land).snow, snowy ? 1 : 0, reason: land.name);
      final skies = {
        for (var slot = 0; slot < 400; slot++)
          Weather(36, slot / 2 + .25, land).name,
      };
      expect(skies.contains('snow'), snowy, reason: land.name);
      expect(skies, contains('clear'));
    }
    final green = PlantLook(Seasons(17, Landscape.volcanicIsland), 36);
    final bare = PlantLook(Seasons(17, Landscape.terracedHills), 36);
    for (var k = 0; k < 40; k++) {
      expect(green('oak', k)!.$1, 'oak');
      expect(green('season-flowers', k), isNotNull);
    }
    expect(
      [
        for (var k = 0; k < 100; k++)
          if (bare('oak', k)!.$1 == 'oak-winter') k,
      ].length,
      greaterThan(60),
    );
  });
}
