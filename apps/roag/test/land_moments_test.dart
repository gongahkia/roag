import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/celebrations.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/land_life.dart';
import 'package:roag/residents.dart';
import 'package:roag/rice.dart';
import 'package:roag/seasonal_life.dart';
import 'package:roag/seasons.dart';
import 'package:roag/terrain.dart';
import 'package:roag/terrain_image.dart';
import 'package:roag/town.dart';
import 'package:roag/weather.dart';

const marsh = Landscape.mistyMarsh;
const hills = Landscape.terracedHills;
const island = Landscape.volcanicIsland;

// moments of the marsh, hills and island, the hills' rice (27), and every
// land's rare sight (29).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final clear = Weather.named('clear')!, rain = Weather.named('rain')!;

  test('the rare sight comes on one dry day a year, apart from festivals', () {
    for (final land in Landscape.values) {
      var found = 0;
      for (final seed in [1, 36, 99, 3793781010]) {
        final m = LandMoments(seed, land), again = LandMoments(seed, land);
        for (var year = 0; year < 25; year++) {
          final day = m.rareDay(year);
          expect(again.rareDay(year), day);
          if (day == null) continue;
          found++;
          expect(day ~/ 20, year);
          final season = day ~/ 5;
          expect(day, isNot(Celebrations.localDay(seed, season, land)));
          expect(day, isNot(Moments.festivalDay(seed, season, land)));
          final sky = Weather(seed, day + .75, land);
          expect(sky.rain + sky.snow, lessThan(.3));
        }
      }
      expect(found, greaterThan(80), reason: '${land.name} $found'); // of 100
    }
  });

  test('each moment keeps to its land, its hours and dry weather', () {
    final seen = <Landscape, Set<String>>{};
    for (final land in Landscape.values) {
      final m = LandMoments(36, land), kinds = seen[land] = {};
      for (var k = 0; k < 40 * 100; k++) {
        final day = k / 100, f = day - day.floor();
        void note(String kind, bool on, bool Function() hours) {
          if (!on) return;
          kinds.add(kind);
          expect(hours(), isTrue, reason: '$kind at $f');
        }

        bool dark() => f > .74 || f < .07;
        note('wisps', m.wisps(day, clear) > 0, dark);
        note('pools', m.pools(day, clear) > 0, dark);
        note('mountain', m.mountain(day, clear) > 0, dark);
        note('bank', m.bank(day, clear) != null, () => f > .06 && f < .41);
        note('sunset', m.sunset(day, clear) > 0, () => f > .55 && f < .81);
        note('cranes', m.cranes(day, clear) != null, () => f >= .5 && f < .65);
        bool noon() => f >= .5 && f < .77;
        note('bloom', m.bloom(day, clear) > 0, () => f > .09 && f < .75);
        note('herd', m.herd(day, clear) != null, () => f > .15 && f < .51);
        note('pod', m.pod(day, clear) != null, noon);
        note('swirl', m.swirl(day, clear) != null, noon);
        note('forest', m.forestGlow(day, clear) > 0, dark);
        note('chime', m.chime(day, clear) > 0, dark);
        note('shower', m.shower(day, clear) > 0, dark);
        expect(m.bloom(day, rain) + m.forestGlow(day, rain), 0);
        expect(m.chime(day, rain) + m.shower(day, rain), 0);
        expect(m.herd(day, rain) ?? m.pod(day, rain), isNull);
        expect(m.swirl(day, rain), isNull);
        expect(m.wisps(day, rain) + m.pools(day, rain), 0);
        expect(m.mountain(day, rain) + m.sunset(day, rain), 0);
        expect(m.bank(day, rain), isNull);
        expect(m.cranes(day, rain), isNull);
        expect(m.wisps(day, clear) * m.pools(day, clear), 0);
      }
    }
    expect(seen.remove(marsh), {'wisps', 'pools', 'bank'});
    expect(seen.remove(hills), {'cranes'});
    expect(seen.remove(island), {'mountain', 'sunset'});
    expect(seen, {
      Landscape.temperate: {'shower'},
      Landscape.tundra: {'herd'},
      Landscape.desert: {'bloom'},
      Landscape.mushroomForest: {'forest'},
      Landscape.crystalHighlands: {'chime'},
      Landscape.autumnWoodland: {'swirl'},
      Landscape.tropicalCoast: {'pod'},
    });
  });

  test('herds and pods keep to clear lanes', () {
    for (final seed in [1, 36, 99, 3793781010]) {
      for (final (land, free) in <(Landscape, bool Function(Ground))>[
        (Landscape.tundra, (g) => !g.water),
        (Landscape.tropicalCoast, (g) => g == Ground.deep),
      ]) {
        final t = Terrain(seed, landscape: land), w = t.width;
        final town = Offset(w * 6.0, t.height * 6.0);
        final lane = openLane(
          t,
          town,
          (i) => free(t.ground[i]),
          half: 2,
          least: 18,
        );
        expect(lane, isNotNull, reason: '$seed ${land.name}');
        expect(lane!.right - lane.left, greaterThanOrEqualTo(18 * 12));
        final y = lane.y ~/ 12;
        for (var x = lane.left ~/ 12; x < lane.right ~/ 12; x++) {
          for (var dy = -2; dy <= 2; dy++) {
            expect(free(t.at(x, y + dy)), isTrue);
          }
        }
        // everyone comes in at one end and has gone by the other.
        expect(along(lane, 0, 90, 90).$2, 0);
        expect(along(lane, 1, 0, 90).$2, 0);
        expect(along(lane, .5, 45, 90).$2, 1);
        if (land != Landscape.tundra) continue;
        final herd = reindeer(t, lane, 5, (.5, 1), built: (_) => false);
        expect(herd.length, greaterThan(8));
        expect(herd.any((d) => d.antlers) && herd.any((d) => !d.antlers), true);
        expect(reindeer(t, lane, 5, (.5, 1), built: (_) => true), isEmpty);
      }
    }
  });

  test('rice turns from water to green to gold to stubble, without jumps', () {
    double green(Color c) => c.g - (c.r + c.b) / 2;
    double gold(Color c) => (c.r + c.g) / 2 - c.b;
    final spring = riceLook(Seasons(20.6)), summer = riceLook(Seasons(27.5));
    final autumn = riceLook(Seasons(32.2)), winter = riceLook(Seasons(37));
    expect(spring.full, 0);
    expect(spring.water.b, greaterThan(spring.water.r));
    expect(green(summer.plants), greaterThan(.2));
    expect(summer.full, greaterThan(.8));
    expect(gold(autumn.plants), greaterThan(.35));
    expect(winter.full, lessThan(.1));
    var last = riceLook(Seasons(0));
    for (var k = 1; k <= 2000; k++) {
      final now = riceLook(Seasons(k / 50));
      for (final (a, b) in [
        (last.water, now.water),
        (last.plants, now.plants),
      ]) {
        expect((a.r - b.r).abs(), lessThan(.03), reason: 'day ${k / 50}');
        expect((a.g - b.g).abs(), lessThan(.03), reason: 'day ${k / 50}');
      }
      expect((last.full - now.full).abs(), lessThan(.05));
      last = now;
    }
  });

  group('fields', () {
    final t = Terrain(36, landscape: hills);
    final masks = parseMasks(
      File('assets/sprites/atlas.json').readAsStringSync(),
    );
    final marks = Uint8List(t.width * t.height * 144 * 4);
    late final Uint8List painted;
    setUpAll(() {
      final (pixels, row) = terrainRows(t, masks, marks);
      for (var y = 0; y < t.height * cellPixels; y++) {
        row(y);
      }
      painted = pixels;
    });

    Town village() {
      final town = Town(t)..now = 0;
      for (var y = 30; y < 66; y += 5) {
        for (var x = 40; x < 90; x += 5) {
          if (t.at(x, y) == Ground.meadow) town.raise(x, y);
        }
      }
      return town;
    }

    RiceFields fields(Town town, double day) {
      town.now = day;
      final d = Details(town), grown = Growth(d, day).items;
      return RiceFields(town, marks)
        ..settle(d, LandSites(town, d, grown), [...d.items, ...grown]);
    }

    test('marking the rice leaves the painted ground as it was', () {
      expect(painted, paintTerrain(t, masks));
      final f = RiceFields(Town(t), marks);
      expect(f.cells.length, greaterThan(200));
      expect(f.cells.every((i) => !t.ground[i].water), isTrue);
    });

    test('people plant in spring and cut in autumn, on open ground', () {
      final town = village(), f = fields(town, 22.3), w = t.width;
      expect(f.plots, isNotEmpty);
      expect(f.plots.length, lessThanOrEqualTo(3));
      for (final i in f.plots) {
        for (final c in [i - 1, i, i + 1]) {
          expect(f.cells, contains(c));
          expect(town.storeys.containsKey(c), isFalse);
        }
        for (final o in f.plots) {
          final apart = (i % w - o % w).abs() + (i ~/ w - o ~/ w).abs();
          expect(o == i || apart >= 8, isTrue);
        }
      }
      expect(fields(village(), 22.3).plots, f.plots);
      final d = Details(town), people = Residents(town);
      people.sync(d, Growth(d, 22.3).items, 22.3);
      (int, int) at(double day, [Weather? sky]) {
        final all = f.life(
          people: people.people,
          season: Seasons(day, hills),
          sky: sky ?? clear,
          day: day,
          clock: 10,
        );
        return (
          all.where((v) => v.straw).length,
          all.where((v) => v.sprite != null).length,
        );
      }

      expect(at(22.3).$1, greaterThan(0));
      expect(at(22.3).$2, 0);
      expect(at(22.3, rain), (0, 0));
      expect(at(22.8), (0, 0)); // everyone is home by evening
      expect(at(27.3), (0, 0));
      expect(at(33.3).$1, greaterThan(0));
      expect(at(34.8).$2, greaterThan(at(32.8).$2)); // sheaves stay out
    });
  });

  test('everything draws, and stays off dry land where it should', () async {
    Future<int> lit(Landscape land, void Function(WeatherArt, Canvas) f) async {
      final t = Terrain(36, landscape: land), art = WeatherArt(t);
      final recorder = PictureRecorder(), canvas = Canvas(recorder);
      canvas.translate(-600, -400);
      f(art, canvas);
      final picture = recorder.endRecording();
      final image = await picture.toImage(320, 240);
      final data = (await image.toByteData())!.buffer.asUint32List();
      picture.dispose();
      image.dispose();
      return data.where((p) => p != 0).length;
    }

    const view = Rect.fromLTWH(600, 400, 320, 240);
    const town = Offset(760, 520);
    final all = <Future<int> Function(double)>[
      (a) => lit(marsh, (w, c) => w.wisps(c, view, 5, a)),
      (a) => lit(marsh, (w, c) => w.glowingPools(c, view, 5, a)),
      (a) => lit(marsh, (w, c) => w.fogBank(c, view, 5, town, (.5, a))),
      (a) => lit(hills, (w, c) => w.craneFlock(c, view, town, (.5, a))),
      (a) => lit(island, (w, c) => w.mountainGlow(c, view, 5, a)),
      (a) => lit(island, (w, c) => w.rainSteam(c, view, 5, a)),
      (a) => lit(island, (w, c) => w.ashSunset(c, view, 5, a)),
    ];
    final spots = {
      40: [const Offset(700, 480), const Offset(800, 560)],
    };
    const temperate = Landscape.temperate, wood = Landscape.autumnWoodland;
    const caps = Landscape.mushroomForest, peaks = Landscape.crystalHighlands;
    all.addAll([
      (a) => lit(wood, (w, c) => w.leafSwirl(c, view, town, 5, (.5, a))),
      (a) => lit(caps, (w, c) => w.forestGlow(c, view, 5, a, spots)),
      (a) => lit(peaks, (w, c) => w.crystalChime(c, view, town, 5, a, spots)),
      (a) => lit(temperate, (w, c) => w.starShower(c, view, 5, a)),
    ]);
    for (final (k, draw) in all.indexed) {
      expect(await draw(1), greaterThan(100), reason: '$k');
      expect(await draw(0), 0, reason: '$k');
    }
  });
}
