import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/daylight.dart';
import 'package:roag/seasons.dart';
import 'package:roag/terrain.dart';
import 'package:roag/weather.dart';

void main() {
  test('a rainbow follows rain, by day and only once it has stopped', () {
    var bows = 0;
    for (var seed = 1; seed < 30; seed++) {
      for (var k = 0; k < 40 * 50; k++) {
        final day = k / 50, sky = Weather(seed, day);
        if (sky.bow == 0) continue;
        bows++;
        expect(sky.bow, inInclusiveRange(0, 1));
        expect(Daylight(day).night, lessThan(.2));
        expect(Weather(seed, day - .5).rain, greaterThan(0));
        expect(Weather(seed, (day * 2).floor() / 2 + .25).rain, 0);
      }
    }
    expect(bows, greaterThan(50));
  });

  test('storms come with rain, wind with dry skies, in every landscape', () {
    for (final land in Landscape.values) {
      var storms = 0, windy = 0, slots = 0;
      for (var seed = 1; seed < 40; seed++) {
        for (var slot = 0; slot < 80; slot++) {
          final sky = Weather(seed, slot / 2 + .25, land);
          slots++;
          if (slot < 2) expect(sky.wind + sky.storm, 0); // a calm start
          if (sky.storm > 0) {
            storms++;
            expect(sky.rain, 1);
          }
          if (sky.wind > 0) {
            windy++;
            expect(sky.rain + sky.fog + sky.snow + sky.dust + sky.spores, 0);
          }
        }
      }
      expect(storms, greaterThan(0), reason: land.name);
      expect(windy / slots, inInclusiveRange(.05, .3), reason: land.name);
    }
  });

  test('a flash is one soft swell, never a flicker', () async {
    final art = WeatherArt(Terrain(36));
    const view = Rect.fromLTWH(0, 0, 40, 30);
    Future<int> light(double t) async {
      final rec = PictureRecorder();
      art.lightning(Canvas(rec), view, t, 1);
      final image = await rec.endRecording().toImage(40, 30);
      final data = (await image.toByteData())!.buffer.asUint8List();
      image.dispose();
      return data.fold<int>(0, (a, b) => a + b);
    }

    final levels = [for (var k = 0; k < 13 * 20; k++) await light(k / 20)];
    var rises = 0, rising = false;
    for (var k = 1; k < levels.length; k++) {
      final up = levels[k] > levels[k - 1];
      if (up && !rising) rises++;
      rising = up;
    }
    expect(rises, 1); // once in thirteen seconds
  });

  test('every kind draws in every landscape', () {
    for (final land in Landscape.values) {
      final art = WeatherArt(Terrain(36, landscape: land));
      final canvas = Canvas(PictureRecorder());
      for (final day in [1.3, 6.3, 11.3, 16.3]) {
        art
          ..rainbow(canvas, const Offset(300, 300), 1)
          ..wind(
            canvas,
            const Rect.fromLTWH(200, 200, 500, 330),
            day * 7,
            1,
            Seasons(day),
            (x, y) => true,
          );
      }
    }
  });
}
