import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/daylight.dart';
import 'package:roag/detail_art.dart';
import 'package:roag/details.dart';
import 'package:roag/landmark_art.dart';
import 'package:roag/landmarks.dart';
import 'package:roag/scene.dart';
import 'package:roag/seasons.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';
import 'package:roag/weather.dart';

Future<List<int>> pixels(void Function(Canvas) draw) async {
  final recorder = PictureRecorder();
  draw(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(120, 120);
  final data = await image.toByteData();
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final terrain = Terrain(1);
  final art = WeatherArt(terrain);
  late SpriteAtlas atlas;
  setUpAll(() async => atlas = await SpriteAtlas.load());
  tearDownAll(() => atlas.image.dispose());

  test(
    'ordinary roofs have their own silhouettes and snow follows their edges',
    () async {
      final shapes = <String>{};
      for (final land in Landscape.values) {
        final t = Terrain(42, width: 12, height: 12, landscape: land);
        t.ground.fillRange(0, t.ground.length, Ground.meadow);
        t.props.clear();
        final town = Town(t)..raise(4, 5);
        final details = Details(town);
        expect(details.layout.landmarks, isEmpty);
        Future<String> silhouette(double snow) async {
          final scene = recordScene(
            town,
            atlas,
            details,
            items: const [],
            snow: snow,
          );
          addTearDown(scene.dispose);
          final rgba = await pixels((c) => c.drawPicture(scene.rows[5]!));
          return [
            for (var y = 48; y < 60; y++)
              for (var x = 48; x < 60; x++) rgba[4 * (y * 120 + x) + 3],
          ].join(',');
        }

        final shape = await silhouette(0);
        shapes.add(shape);
        if (Seasons(16, land).snow > 0) {
          expect(await silhouette(1), shape, reason: land.name);
        }
      }
      expect(shapes, hasLength(Landscape.values.length));
    },
  );

  test('joined roofs cover the rear wall across both columns', () async {
    for (final land in Landscape.values) {
      final t = Terrain(42, width: 12, height: 12, landscape: land);
      t.ground.fillRange(0, t.ground.length, Ground.meadow);
      t.props.clear();
      final town = Town(t)
        ..raise(4, 4)
        ..raise(4, 5)
        ..raise(5, 4)
        ..raise(5, 5);
      final details = Details(town);
      expect(details.layout.landmarks, isEmpty);
      final scene = recordScene(town, atlas, details, items: const []);
      addTearDown(scene.dispose);
      // draw the front row alone so the rear wall can't hide a hole.
      final rgba = await pixels((c) => c.drawPicture(scene.rows[5]!));
      for (var y = 48; y < 60; y++) {
        for (var x = 48; x < 72; x++) {
          expect(
            rgba[4 * (y * 120 + x) + 3],
            255,
            reason: '${land.name} at $x, $y',
          );
        }
      }
      expect(scene.windows.where((w) => w.row == 5), hasLength(2));
      final lights = recordLights(scene, atlas, t, .8);
      addTearDown(lights.dispose);
      expect(scene.lit, containsAll([t.index(4, 5), t.index(5, 5)]));
    }
  });

  test('tall props and their lights yield to doors and paths', () {
    for (final land in [Landscape.mushroomForest, Landscape.crystalHighlands]) {
      final t = Terrain(42, width: 12, height: 12, landscape: land);
      t.ground.fillRange(0, t.ground.length, Ground.meadow);
      t.props
        ..clear()
        ..add(
          Prop(
            5,
            6,
            land == Landscape.mushroomForest ? 'mushroom' : 'wild-crystal',
            0,
            0,
            scale: 2,
          ),
        );
      final town = Town(t);
      int lights({bool path = false}) {
        final details = Details(town);
        if (path) details.paths[t.index(5, 5)] = 17;
        final scene = recordScene(
          town,
          atlas,
          details,
          look: PlantLook(Seasons(1, land), 42),
        );
        addTearDown(scene.dispose);
        return scene.wildLights[6]?.length ?? 0;
      }

      expect(lights(), 1);
      expect(lights(path: true), 0);
      town.raise(5, 5);
      expect(lights(), 0);
      town.lower(5, 5);
      expect(lights(), 1);
      town.raise(5, 6);
      expect(lights(), 0);
    }
  });

  test(
    'regional paving patterns and walkways keep the same footprint',
    () async {
      final patterns = <String>{}, spans = <String>{};
      for (final land in Landscape.values) {
        final look = PlantLook(Seasons(6, land), 36);
        final rgba = await pixels((c) {
          drawGround(
            c,
            atlas,
            [
              Detail(Kind.path, 2, 2, variant: 1, mask: 17),
              Detail(Kind.path, 3, 2, variant: 1, mask: 17),
              Detail(Kind.square, 4, 2),
            ],
            const {},
            look,
          );
          drawDetail(c, atlas, null, Detail(Kind.walkway, 2, 5), look);
        });
        int channel(int x, int y, int offset) =>
            rgba[(y * 120 + x) * 4 + offset];
        int alpha(int x, int y) => channel(x, y, 3);
        for (var x = 24; x < 60; x++) {
          expect(alpha(x, 30), 255, reason: 'paving seam in ${land.name}');
        }
        for (var x = 24; x < 36; x++) {
          expect(alpha(x, 59), 255);
          for (var y = 60; y < 72; y++) {
            expect(alpha(x, y), 0);
          }
        }
        // compare shapes independently of their colours.
        patterns.add(
          [
            for (var y = 24; y < 36; y++)
              for (var x = 48; x < 60; x++)
                channel(x, y, 0) == channel(48, 24, 0) ? 0 : 1,
          ].join(),
        );
        spans.add(
          [
            for (var y = 48; y < 60; y++)
              for (var x = 24; x < 36; x++) alpha(x, y),
          ].join(','),
        );
      }
      expect(patterns, hasLength(Landscape.values.length));
      expect(spans, hasLength(Landscape.values.length));
    },
  );

  test(
    'old path arms meet a rerouted road until the grass grows back',
    () async {
      // the old turns point into a straight road that no longer points back.
      for (final dir in [0, 2, 4, 6]) {
        final (dx, dy) = dirs[dir];
        final old = Detail(
          Kind.path,
          4 - dx,
          4 - dy,
          mask: 1 << dir,
          variant: Detail.fadingPath,
        );
        final road = Detail(Kind.path, 4, 4, mask: dx == 0 ? 17 : 68);
        Future<int> join(Landscape land, double opacity) async {
          final rgba = await pixels((canvas) {
            drawGround(
              canvas,
              atlas,
              [old, road],
              {old.key: opacity},
              PlantLook(Seasons(6, land), 36),
            );
          });
          // sample the gap, one pixel in from the edge of the live tile.
          final x = 54 - dx * 5, y = 54 - dy * 5;
          return rgba[(y * 120 + x) * 4 + 3];
        }

        for (final land in Landscape.values) {
          final full = await join(land, 1), fading = await join(land, .3);
          expect(
            full,
            255,
            reason: 'link from ${old.x},${old.y} in ${land.name}',
          );
          expect(fading, inExclusiveRange(0, full));
          expect(await join(land, 0), 0);
        }
      }
    },
  );

  test(
    'water glints, smoke and hawks move and disappear at zero strength',
    () async {
      final ocean = terrain.ground.indexOf(Ground.deep);
      final view = Rect.fromLTWH(
        (ocean % terrain.width) * 12.0,
        (ocean ~/ terrain.width) * 12.0,
        120,
        120,
      );
      Future<List<int>> glints(double time, double amount) => pixels((canvas) {
        canvas.translate(-view.left, -view.top);
        art.shimmer(canvas, view, time, amount);
      });
      Future<List<int>> smoke(double time, double amount) => pixels(
        (canvas) => art.smoke(
          canvas,
          const Offset(50, 60),
          time,
          Color.fromRGBO(128, 145, 153, amount),
        ),
      );
      Future<List<int>> hawks(double time, double amount) => pixels((canvas) {
        canvas.scale(.2);
        canvas.translate(-500, -300);
        art.hawks(
          canvas,
          atlas,
          const Rect.fromLTWH(500, 300, 600, 600),
          time,
          amount,
        );
      });
      for (final draw in [glints, smoke, hawks]) {
        final visible = await draw(16, 1);
        expect(visible.any((v) => v != 0), isTrue);
        expect(visible, isNot(await draw(16.5, 1)));
        expect((await draw(16, 0)).every((v) => v == 0), isTrue);
      }
    },
  );

  test('local light fades with the sky and yields to other weather', () {
    expect(Weather.named('clear')!.clearLight, closeTo(1, 1e-9));
    for (final name in [
      'cloudy',
      'rain',
      'fog',
      'dust',
      'snow',
      'spores',
      'glints',
    ]) {
      expect(Weather.named(name)!.clearLight, 0, reason: name);
    }
    final seed = List.generate(
      100,
      (i) => i,
    ).firstWhere((i) => Weather(i, .75).name == 'cloudy');
    expect(Weather(seed, .54).clearLight, closeTo(.5, 1e-9));
  });

  test('mist stays near water and heat rises from dry sand', () async {
    const view = Rect.fromLTWH(0, 0, 120, 120);
    final recorder = PictureRecorder();
    Canvas(recorder).drawColor(const Color(0xffd6a869), BlendMode.src);
    final picture = recorder.endRecording();
    final ground = await picture.toImage(120, 120);
    picture.dispose();
    addTearDown(ground.dispose);
    for (final land in [Landscape.temperate, Landscape.desert]) {
      final t = Terrain(36, width: 10, height: 10, landscape: land);
      final art = WeatherArt(t);
      final wet = land == Landscape.temperate;
      double strength(double day) =>
          art.groundStrength(Daylight(day, land), Seasons(day, land));
      expect(strength(wet ? .09 : .38), 1);
      expect(strength(.85), 0);
      if (wet) expect(strength(16.09), 0);
      Future<List<int>> frame(double time) => pixels((c) {
        if (wet) {
          art.mist(c, view, time, 1);
        } else {
          art.heat(c, view, time, 1, ground, Paint());
        }
      });
      t.ground.fillRange(0, t.ground.length, wet ? Ground.meadow : Ground.lake);
      expect(await frame(2), everyElement(0));
      t.ground.fillRange(0, t.ground.length, wet ? Ground.lake : Ground.meadow);
      final first = await frame(2);
      expect(first.any((v) => v != 0), isTrue);
      expect(await frame(3), isNot(first));
    }
  });

  test('night effects track the world and visible sources', () async {
    const sources = {
      4: [Offset(30, 65), Offset(70, 65), Offset(95, 65)],
    };
    const view = Rect.fromLTWH(0, 0, 120, 120);
    for (final land in [
      Landscape.tundra,
      Landscape.mushroomForest,
      Landscape.crystalHighlands,
    ]) {
      final art = WeatherArt(
        Terrain(36, width: 12, height: 12, landscape: land),
      );
      Future<List<int>> frame(
        double t, {
        double amount = 1,
        bool empty = false,
        Rect bounds = view,
      }) => pixels(
        (c) => art.nightLights(
          c,
          atlas,
          bounds,
          t,
          amount,
          empty ? const {} : sources,
        ),
      );
      expect(await frame(1, amount: 0), everyElement(0));
      if (land != Landscape.tundra) {
        expect(await frame(1, empty: true), everyElement(0));
      }
      final first = await frame(1);
      expect(first.any((v) => v != 0), isTrue, reason: land.name);
      expect(await frame(2), isNot(first));
      expect(await frame(1, bounds: view.inflate(20)), first);
    }
  });

  test(
    'edited blocks settle on their cell and shrink away after removal',
    () async {
      final town = Town(terrain)..raise(63, 48);
      final layout = TownLayout(town);
      final building = BlockMotion(63, 48, 0, true);
      final removing = BlockMotion(63, 48, 0, false);
      Future<List<int>> frame(BlockMotion motion, double t) => pixels((canvas) {
        canvas.translate(50 - 63 * 12, 60 - 48 * 12);
        motion.draw(canvas, atlas, town, layout, t, 0);
      });
      final settled = await frame(building, BlockMotion.standard);
      expect(await frame(building, 0), isNot(settled));
      expect(await frame(building, .5), settled);
      expect(town.lower(63, 48), isTrue);
      expect((await frame(removing, .12)).any((v) => v != 0), isTrue);
      expect((await frame(removing, .24)).every((v) => v == 0), isTrue);
      expect(town.storeys, isEmpty);
    },
  );

  test('clock hands follow game time while sails, flags and signs follow real time', () async {
    Future<List<int>> frame(Landmark kind, double clock, double day) =>
        pixels((canvas) {
          canvas.scale(3);
          LandmarkMotion(
            kind,
            const Offset(14, 9),
            2,
            0,
          ).draw(canvas, atlas, clock, day);
        });
    for (final kind in [
      Landmark.windmill,
      Landmark.clockworkWorkshop,
      Landmark.sporeTower,
      Landmark.floatingShrine,
      Landmark.prismTower,
      Landmark.castle,
      Landmark.watchtower,
      Landmark.shop,
    ]) {
      final start = await frame(kind, 0, .375);
      expect(start.any((v) => v != 0), isTrue);
      expect(await frame(kind, .8, .375), isNot(start), reason: kind.name);
      expect(await frame(kind, 0, .5), start);
    }
    for (final kind in [Landmark.clock, Landmark.townHall]) {
      final noon = await frame(kind, 0, .375);
      expect(await frame(kind, 15, .375), noon);
      expect(await frame(kind, 0, .5), isNot(noon));
      expect(await frame(kind, 0, .375 + 1 / 96), isNot(noon));
    }
  });

  test('the floating shrine clears its base throughout the hover', () async {
    const kind = Landmark.floatingShrine;
    const roof = Rect.fromLTWH(48, 36, 12, 12);
    final shrine = LandmarkMotion(kind, roof.topLeft, 2, 0);
    for (final clock in [0.0, 1.0, 2.0, 3.0]) {
      final rgba = await pixels((canvas) {
        drawLandmark(canvas, atlas, kind, roof, 2, const Color(0xff000000), 0);
        shrine.draw(canvas, atlas, clock, .3);
      });
      int alpha(int y) => rgba[4 * (y * 120 + 54) + 3];
      expect(alpha(36), 255);
      expect(alpha(48), 255);
      for (var y = 45; y < 48; y++) {
        expect(alpha(y), 0);
      }
    }
  });

  test('the night beam sweeps across water and stays off land', () async {
    final coast = Terrain(1);
    coast.ground.fillRange(0, coast.ground.length, Ground.meadow);
    coast.ground.fillRange(0, coast.width * 5, Ground.deep);
    final beam = Beacon(coast, const Offset(60, 72), 0);
    Future<List<int>> frame(double t, double night) =>
        pixels((canvas) => beam.draw(canvas, t, night));
    expect(await frame(0, 0), everyElement(0));
    final lit = await frame(0, 1);
    expect(lit.any((v) => v != 0), isTrue);
    expect(lit.skip(60 * 120 * 4), everyElement(0));
    expect(await frame(1, 1), isNot(lit));
  });

  test('snow accumulates on spires and battlements in stages', () async {
    for (final kind in [
      Landmark.clock,
      Landmark.castle,
      Landmark.watchtower,
      Landmark.aqueduct,
    ]) {
      Future<int> ice(double snow) async {
        final rgba = await pixels(
          (canvas) => drawLandmark(
            canvas,
            atlas,
            kind,
            const Rect.fromLTWH(20, 20, 12, 12),
            5,
            const Color(0xff000000),
            snow,
          ),
        );
        var count = 0;
        for (var i = 0; i < rgba.length; i += 4) {
          if (rgba[i] == 0xe5 && rgba[i + 1] == 0xed && rgba[i + 2] == 0xf2) {
            count++;
          }
        }
        return count;
      }

      final dusting = await ice(.5);
      expect(dusting, greaterThan(await ice(0)), reason: kind.name);
      expect(await ice(1), greaterThan(dusting), reason: kind.name);
    }
  });

  test('chimneys meet both slopes of a shared roof', () async {
    for (final land in Landscape.values) {
      final t = Terrain(42, width: 12, height: 12, landscape: land);
      t.ground.fillRange(0, t.ground.length, Ground.meadow);
      t.props.clear();
      final town = Town(t)
        ..raise(4, 5)
        ..raise(5, 5);
      final scene = recordScene(town, atlas, Details(town), items: const []);
      addTearDown(scene.dispose);
      final rgba = await pixels((c) => c.drawPicture(scene.rows[5]!));
      for (final x in [4, 5]) {
        final tip = chimneyTop(town, Detail(Kind.chimney, x, 5, variant: 1));
        final base = tip.dy.toInt() + 7;
        for (var dx = -1; dx <= 1; dx++) {
          expect(
            rgba[4 * (base * 120 + tip.dx.floor() + dx) + 3],
            255,
            reason: land.name,
          );
        }
      }
    }
  });

  test('smoke starts at the chimney cap and respects the roof height', () {
    final town = Town(terrain)..raise(63, 48);
    final tip = chimneyTop(town, Detail(Kind.chimney, 63, 48, variant: 1));
    expect(tip.dy, 47 * 12 - 3);
    expect(tip.dx, inInclusiveRange(63 * 12 + 4, 63 * 12 + 9));
  });
}
