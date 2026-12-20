import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/snow.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';
import 'package:roag/weather.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t = Terrain(36);
  t.ground.fillRange(0, t.ground.length, Ground.meadow);
  final clear = Weather.named('clear')!;

  Town square() {
    final town = Town(t);
    for (var k = 0; k < 3; k++) {
      town
        ..raise(60 + k, 44)
        ..raise(59, 45 + k)
        ..raise(63, 45 + k);
    }
    return town;
  }

  final moments = Moments(Details(square()));
  const times = {
    Moment.petals: .381,
    Moment.balloons: 7.28,
    Moment.flock: 12.289,
    Moment.frost: 15.38,
    Moment.lanterns: 8.795,
    Moment.stars: 6.923,
  };

  test('brief, repeatable windows respect daylight and leave quiet days', () {
    final reload = Moments(Details(square()));
    for (final e in times.entries) {
      final frame = moments.at(e.value, clear)!;
      expect(frame.kind, e.key);
      expect(frame.phase, closeTo(.5, .06));
      expect(reload.at(e.value, clear), frame);
      expect(moments.at(e.value - .1, clear), isNull);
      expect(moments.at(e.value + .1, clear), isNull);
    }
    for (var d = 0; d < 40; d += 5) {
      // a wet lantern evening sends the lanterns on to the next evening too.
      final season = d ~/ 5, seed = moments.seed, land = moments.land;
      bool movedInto(int s) =>
          s >= 0 &&
          Moments.festivalDay(seed, s, land) != Moments.lanternDay(seed, s) &&
          Moments.festivalDay(seed, s, land) ~/ 5 == season;
      final moved = movedInto(season) || movedInto(season - 1);
      final events = <Moment>[];
      for (var i = 0; i < 5; i++) {
        final active = <Moment>{};
        for (var j = 0; j < 100; j++) {
          final frame = moments.at(d + i + j / 100, clear);
          if (frame != null) active.add(frame.kind);
        }
        expect(active.length, lessThanOrEqualTo(moved ? 2 : 1));
        events.addAll(active);
      }
      expect(events, hasLength(moved ? 5 : 4));
      expect(events, containsAll([Moment.lanterns, Moment.stars]));
    }
  });

  test('rain, fog and snowfall suppress moments, stars need clear skies', () {
    for (final name in ['rain', 'fog', 'snow']) {
      for (final day in times.values) {
        expect(moments.at(day, Weather.named(name)!), isNull);
      }
    }
    final cloudy = Weather.named('cloudy')!;
    expect(moments.at(times[Moment.stars]!, cloudy), isNull);
    expect(moments.at(times[Moment.flock]!, cloudy), isNotNull);
  });

  test('launches depend on the current square or dock', () {
    final town = square();
    final balloon = times[Moment.balloons]!, lantern = times[Moment.lanterns]!;
    for (final day in [balloon, lantern]) {
      expect(moments.at(day, clear)!.centre, const Offset(738, 558));
    }
    town.raise(61, 46);
    final filled = Moments(Details(town));
    expect(filled.at(lantern, clear), isNull);
    final coast = Terrain(36);
    coast.ground.fillRange(0, coast.ground.length, Ground.meadow);
    coast.ground[coast.index(10, 9)] = Ground.deep;
    final dock = Moments(Details(Town(coast)..raise(10, 10)));
    expect(dock.at(lantern, clear)!.centre, const Offset(126, 114));
    expect(dock.at(balloon, clear), isNull);
    final empty = Moments(Details(Town(t)));
    expect(empty.at(lantern, clear), isNull);
    expect(empty.at(balloon, clear), isNull);
    expect(empty.at(times[Moment.stars]!, clear), isNotNull);
  });

  late SpriteAtlas atlas;
  setUpAll(() async => atlas = await SpriteAtlas.load());
  tearDownAll(() => atlas.image.dispose());
  final art = WeatherArt(t);
  final snow = paintSnow(t, 1);
  Future<Uint8List> render(double day, {bool bare = false}) async {
    final frame = moments.at(day, clear)!;
    final view = Rect.fromCenter(center: frame.centre, width: 300, height: 240);
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)..translate(-view.left, -view.top);
    if (frame.kind == Moment.frost) {
      art.frost(
        canvas,
        atlas,
        view,
        frame,
        bare ? Uint8List(snow.length) : snow,
      );
    }
    art.overhead(canvas, atlas, view, frame);
    final pic = recorder.endRecording();
    final image = await pic.toImage(300, 240);
    final bytes = await image.toByteData();
    image.dispose();
    pic.dispose();
    return bytes!.buffer.asUint8List();
  }

  test(
    'every moment draws, holds when paused and advances with game time',
    () async {
      for (final e in times.entries) {
        final first = await render(e.value);
        expect(first.any((b) => b != 0), isTrue, reason: e.key.name);
        expect(await render(e.value), first);
        expect(await render(e.value + .004), isNot(first), reason: e.key.name);
      }
      expect(
        (await render(times[Moment.frost]!, bare: true)).every((b) => b == 0),
        isTrue,
      );
    },
  );
}
