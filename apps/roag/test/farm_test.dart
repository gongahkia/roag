import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/residents.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  // a loose village on open meadow, built on day 1.
  (Town, Details) village() {
    final t = Terrain(36);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    t.props.clear();
    final town = Town(t)..now = 1;
    for (var y = 20; y < 60; y += 7) {
      for (var x = 20; x < 100; x += 7) {
        town.raise(x, y);
      }
    }
    return (town, Details(town));
  }

  // growth by game day [day]: ages are measured from the town's clock.
  List<Detail> grow(Town town, Details d, double day) =>
      Growth(d, (town..now = day).now).items;

  test('farmland is tilled, sprouts, then ripens at the town\'s edge', () {
    final (town, d) = village();
    expect(grow(town, d, 1.5).where((i) => i.kind == Kind.field), isEmpty);
    final stages = <int>{};
    for (var day = 2.0; day < 12; day += .5) {
      final grown = grow(town, d, day);
      for (final f in grown.where((i) => i.kind == Kind.field)) {
        stages.add(f.variant);
        final x = f.x, y = f.y;
        // never on a home, a path or right beside a home.
        expect(town.heightAt(x, y), 0);
        expect(d.paths.containsKey(y * town.terrain.width + x), isFalse);
        for (final (dx, dy) in dirs) {
          expect(town.heightAt(x + dx, y + dy), 0);
        }
      }
    }
    expect(stages, containsAll([10, 11, 12]));
    final late = grow(town, d, 12);
    expect(late.where((i) => i.sprite == 'farm-scarecrow'), isNotEmpty);
    expect(late.where((i) => i.sprite == 'farm-trough'), isNotEmpty);
  });

  test('paddock animals walk with the residents, not as still pictures', () {
    final (town, d) = village();
    final grown = grow(town, d, 12);
    final herd = grown
        .where((i) => i.kind == Kind.yard && i.variant == 1)
        .map((i) => i.y * town.terrain.width + i.x)
        .toSet();
    expect(herd, isNotEmpty);
    final r = Residents(town)..sync(d, grown, 12);
    final walking = {
      for (final a in r.animals)
        if (a.kind == Critter.yard) a.cell,
    };
    expect(walking, containsAll(herd));
  });

  test('each landscape farms its own way', () {
    const expected = {
      Landscape.mushroomForest: (
        {'mushroom', 'wild-mushrooms'},
        {'yard-pig', 'yard-hen'},
      ),
      Landscape.crystalHighlands: (
        {'farm-carrot', 'farm-cabbage', 'vegetables'},
        {'yard-llama', 'yard-goat'},
      ),
      Landscape.tundra: (
        {'farm-cabbage', 'farm-carrot'},
        {'yard-goat', 'yard-horse'},
      ),
      Landscape.desert: (
        {'works-grapes', 'farm-carrot'},
        {'yard-goat', 'yard-llama'},
      ),
      Landscape.autumnWoodland: (
        {'land-pumpkin', 'farm-corn'},
        {'yard-pig', 'yard-goat'},
      ),
      Landscape.tropicalCoast: (
        {'coast-banana', 'village-wheat'},
        {'yard-pig', 'yard-hen'},
      ),
      Landscape.mistyMarsh: (
        {'marsh-cranberry', 'marsh-cress'},
        {'yard-goat', 'yard-hen'},
      ),
      Landscape.terracedHills: (
        {'village-wheat', 'hills-radish'},
        {'yard-cow', 'yard-hen'},
      ),
      Landscape.volcanicIsland: (
        {'ember-berries', 'ember-pepper'},
        {'yard-goat', 'yard-pig'},
      ),
    };
    for (final MapEntry(key: land, value: (crops, herds)) in expected.entries) {
      final t = Terrain(0x80000003, landscape: land);
      t.ground.fillRange(0, t.ground.length, Ground.meadow);
      t.props.clear();
      final town = Town(t)..now = 1;
      for (var y = 20; y < 60; y += 7) {
        for (var x = 20; x < 100; x += 7) {
          town.raise(x, y);
        }
      }
      final grown = grow(town, Details(town), 12);
      final fields = {
        for (final i in grown)
          if (i.kind == Kind.field) i.sprite,
      };
      final animals = {
        for (final i in grown)
          if (i.kind == Kind.yard && i.variant == 1) i.sprite,
      };
      expect(fields, isNotEmpty, reason: t.landscape.name);
      expect(crops.containsAll(fields), isTrue, reason: '$fields');
      expect(herds.containsAll(animals), isTrue, reason: '$animals');
      if (land == Landscape.desert || land == Landscape.tropicalCoast) {
        expect(grown.where((i) => i.variant == 27), isNotEmpty); // palms
      }
    }
  });
}
