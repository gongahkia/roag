import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/save.dart';
import 'package:roag/seasons.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/terrain_image.dart';
import 'package:roag/town.dart';
import 'package:roag/town_name.dart';
import 'package:roag/weather.dart';

void main() {
  final frost = townSeed('Frostfall'), amber = townSeed('Amber Dunes');

  final grove = townSeed('Toadstool'), peak = townSeed('Quartz Peak');

  test(
    'names select repeatable landscapes and numeric worlds stay temperate',
    () {
      expect(Landscape.forSeed(grove), Landscape.mushroomForest);
      expect(Landscape.forSeed(peak), Landscape.crystalHighlands);
      expect(Landscape.forSeed(frost), Landscape.tundra);
      expect(Landscape.forSeed(amber), Landscape.desert);
      expect(
        Landscape.forSeed(townSeed('  amber    DUNES ')),
        Landscape.desert,
      );
      expect(Landscape.forSeed(townSeed('Driftwood')), Landscape.temperate);
      for (final seed in [1, 36, 0x7fffffff]) {
        expect(Landscape.forSeed(seed), Landscape.temperate);
      }
    },
  );

  test(
    'different landforms, buildable centres, regional plants and textures',
    () {
      final atlas = File('assets/sprites/atlas.json').readAsStringSync();
      final frames = SpriteAtlas.parseFrames(atlas);
      final masks = parseMasks(atlas);
      expect(masks.keys, containsAll(['tex-dune', 'tex-desert']));
      for (final seed in [frost, amber]) {
        final t = Terrain(seed);
        final original = Terrain(seed, landscape: Landscape.temperate);
        expect(t.elevation, isNot(original.elevation));
        expect(t.ground, Terrain(seed).ground);
        expect(t.count(Ground.meadow), greaterThan(t.ground.length ~/ 3));
        expect(t.count(Ground.lake), greaterThan(0));
        final plants = t.props.map((p) => p.sprite).toSet();
        expect(plants.difference(frames.keys.toSet()), isEmpty);
        if (seed == amber) {
          expect(plants, containsAll(['wild-cactus', 'habitat-palm-a']));
          expect(t.rivers, hasLength(1));
        } else {
          expect(plants, containsAll(['spruce', 'polar-pines']));
          expect(t.rivers.length, greaterThan(1));
        }
        final small = Terrain(seed, width: 24, height: 18);
        expect(paintTerrain(small, masks), isNot(paintTerrain(small)));
        final town = Town(t);
        expect(town.raise(64, 48), isTrue);
        expect(town.raise(64, 48), isTrue);
        expect(town.lower(64, 48), isTrue);
        expect(town.heightAt(64, 48), 1);
      }
    },
  );

  test('some names open an autumn woodland, turning all year', () {
    final seed = townSeed('Maplewood');
    expect(Landscape.forSeed(seed), Landscape.autumnWoodland);
    final share = [
      for (var i = 0; i < 1200; i++)
        if (Landscape.forSeed(townSeed('Town $i')) == Landscape.autumnWoodland)
          i,
    ];
    expect(share.length, inInclusiveRange(150, 250));
    final t = Terrain(seed);
    expect(t.ground, Terrain(seed).ground);
    expect(t.rivers.length, greaterThan(2));
    final open = t.count(Ground.meadow), wood = t.count(Ground.forest);
    expect(wood, greaterThan(t.ground.length * .2));
    expect(open + wood, greaterThan(t.ground.length * .5));
    final frames = SpriteAtlas.parseFrames(
      File('assets/sprites/atlas.json').readAsStringSync(),
    );
    final plants = t.props.map((p) => p.sprite).toSet();
    expect(plants, containsAll(['wood-poplar', 'court-shrub', 'oak']));
    expect(plants.difference(frames.keys.toSet()), isEmpty);
    // bare trees only in winter, and snow with them.
    int bare(double day) {
      final look = PlantLook(Seasons(day, t.landscape), seed);
      return [
        for (var k = 0; k < 100; k++)
          if (look('oak', k)!.$1 == 'oak-winter') k,
      ].length;
    }

    expect([bare(2), bare(7), bare(12)], [0, 0, 0]);
    expect(bare(17), inInclusiveRange(60, 95));
    expect(Seasons(17, t.landscape).snow, 1);
  });

  test('some names open a tropical island, green and warm all year', () {
    final seed = townSeed('Coral Cove');
    expect(Landscape.forSeed(seed), Landscape.tropicalCoast);
    final share = [
      for (var i = 0; i < 1200; i++)
        if (Landscape.forSeed(townSeed('Town $i')) == Landscape.tropicalCoast)
          i,
    ];
    expect(share.length, inInclusiveRange(120, 220));
    final frames = SpriteAtlas.parseFrames(
      File('assets/sprites/atlas.json').readAsStringSync(),
    );
    for (final name in ['Coral Cove', 'Palm Cove', 'Pearl Bay', 'Lagoon']) {
      final t = Terrain(townSeed(name));
      expect(t.landscape, Landscape.tropicalCoast, reason: name);
      expect(t.coastal, isTrue);
      expect(t.ground, Terrain(t.seed).ground);
      expect(t.at(64, 48).water, isFalse, reason: 'dry ground to start on');
      expect(t.count(Ground.beach), greaterThan(400));
      expect(t.count(Ground.shallows), greaterThan(900));
      // the sea is in or near the opening view.
      var sea = false;
      for (var y = 30; y < 66; y++) {
        for (var x = 38; x < 90; x++) {
          if (t.at(x, y) == Ground.shallows) sea = true;
        }
      }
      expect(sea, isTrue, reason: name);
      final plants = t.props.map((p) => p.sprite).toSet();
      expect(plants, containsAll(['habitat-palm-a', 'coast-coral']));
      expect(plants.difference(frames.keys.toSet()), isEmpty);
    }
    for (final day in [2.0, 7.0, 12.0, 17.0]) {
      final season = Seasons(day, Landscape.tropicalCoast);
      final look = PlantLook(season, seed);
      expect(season.snow, 0);
      for (var k = 0; k < 40; k++) {
        expect(look('oak', k)!.$1, 'oak');
        expect(look('season-flowers', k), isNotNull);
      }
    }
    for (var slot = 0; slot < 200; slot++) {
      final sky = Weather(seed, slot / 2 + .25, Landscape.tropicalCoast);
      expect(sky.name, isNot('snow'));
    }
  });

  test(
    'wooded hollows and crystal shelves have distinct plants and terrain',
    () {
      final frames = SpriteAtlas.parseFrames(
        File('assets/sprites/atlas.json').readAsStringSync(),
      );
      for (final seed in [grove, peak]) {
        final t = Terrain(seed);
        final again = Terrain(seed);
        expect(t.ground, again.ground);
        final symbols = t.props.map((p) => p.sprite).toSet();
        expect(symbols.difference(frames.keys.toSet()), isEmpty);
        expect(t.props.where((p) => p.scale > 1).map((p) => p.sprite).toSet(), {
          seed == grove ? 'mushroom' : 'wild-crystal',
        });
        final old = Terrain(seed, landscape: Landscape.temperate);
        expect(t.elevation, isNot(old.elevation));
        if (seed == grove) {
          expect(symbols, containsAll(['wild-mushrooms', 'shore-willow']));
          expect(t.count(Ground.forest), greaterThan(old.count(Ground.forest)));
        } else {
          expect(symbols, containsAll(['spruce', 'habitat-flowering-sprig']));
          expect(frames, contains('wild-crystal-edge'));
          expect(t.count(Ground.rock), greaterThan(old.count(Ground.rock)));
        }
        final town = Town(t);
        expect(town.raise(64, 48), isTrue);
        expect(town.raise(64, 48), isTrue);
        expect(town.lower(64, 48), isTrue);
        expect(town.heightAt(64, 48), 1);
      }
    },
  );

  test('a 10b save keeps its temperate land when the name now picks fantasy terrain', () {
    for (final seed in [grove, peak]) {
      final raw = WorldSave(1, 1, false, {}, {}, {}).encode();
      final saved = WorldSave.landscapeOf(jsonDecode(raw));
      expect(saved, Landscape.temperate);
      expect(saved, isNot(Landscape.forSeed(seed)));
      final town = Town(Terrain(seed, landscape: saved));
      expect(WorldSave.decode(raw, town, 4).encode(), raw);
    }
  });

  test('spores and glints blend in and stay in their own landscapes', () {
    for (final seed in [grove, peak]) {
      final land = Landscape.forSeed(seed);
      final kind = seed == grove ? 'spores' : 'glints';
      double strength(double day) {
        final sky = Weather(seed, day, land);
        expect(seed == grove ? sky.glints : sky.spores, 0);
        return seed == grove ? sky.spores : sky.glints;
      }

      expect(strength(.25), 0);
      final slot = List.generate(
        80,
        (i) => i,
      ).firstWhere((i) => strength(i / 2 + .25) == 1);
      expect(Weather(seed, slot / 2 + .25, land).name, kind);
      expect(strength(slot / 2 + .04), closeTo(.5, 1e-10));
      expect(Seasons(17, land).snow, seed == grove ? 0 : 1);
    }
  });

  test(
    'legacy named towns keep their original terrain before validating blocks',
    () {
      const seed = 3384811745;
      final old = <String, dynamic>{
        'name': 'Willow Brook',
        'day': 2.0,
        'paused': true,
        'speed': 1,
        'blocks': [
          [5948, 3, .5],
        ],
        'paths': [],
        'fading': [],
      };
      expect(Terrain(seed).ground[5948], Ground.rock);
      final t = Terrain(seed, landscape: WorldSave.landscapeOf(old));
      expect(t.ground[5948], Ground.meadow);
      final town = Town(t);
      final save = WorldSave.fromMap(old, town, 4)..restore(town);
      expect(town.storeys, {5948: 3});
      expect(jsonDecode(save.encode())['landscape'], 'temperate');
      expect(
        () => WorldSave.landscapeOf({'landscape': 'unknown'}),
        throwsArgumentError,
      );
    },
  );

  test(
    'saved landscape is restored and cannot be loaded against different land',
    () {
      for (final seed in [frost, amber, grove, peak]) {
        final t = Terrain(seed);
        final save = WorldSave(
          2,
          1,
          false,
          {t.index(64, 48): (2, 1.0)},
          {},
          {},
          landscape: t.landscape,
        );
        final raw = save.encode();
        expect(WorldSave.landscapeOf(jsonDecode(raw)), t.landscape);
        expect(WorldSave.decode(raw, Town(t), 4).encode(), raw);
        final wrong = Town(Terrain(seed, landscape: Landscape.temperate));
        expect(() => WorldSave.decode(raw, wrong, 4), throwsFormatException);
      }
    },
  );

  test('dry winters, tundra thaw and regional weather across five years', () {
    const dry = Landscape.desert, cold = Landscape.tundra;
    final kinds = <String>{};
    for (var slot = 1; slot < 200; slot++) {
      final day = slot / 2 + .25;
      final sand = Weather(amber, day, dry), ice = Weather(frost, day, cold);
      expect(sand.snow, 0);
      expect(Seasons(day, dry).snow, 0);
      expect(ice.dust, 0);
      if (Seasons(day).index != 1) expect(ice.rain, 0);
      if (sand.dust > 0) {
        final mid = Weather(amber, slot / 2 + .04, dry);
        expect(
          mid.dust,
          closeTo((1 + Weather(amber, day - .5, dry).dust) / 2, 1e-10),
        );
      }
      kinds.addAll([sand.name, ice.name]);
    }
    expect(kinds, containsAll(['dust', 'snow', 'rain', 'fog']));
    expect(Seasons(1, cold).snow, greaterThan(0));
    expect(Seasons(7, cold).snow, 0);
    expect(Seasons(17, cold).snow, 1);
    expect(PlantLook(Seasons(17, dry), amber)('oak', 1)!.$1, 'habitat-palm-a');
    expect(PlantLook(Seasons(1, cold), frost)('oak', 1)!.$1, 'spruce');
  });
}
