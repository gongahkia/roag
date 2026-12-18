import 'package:flutter_test/flutter_test.dart';
import 'package:roag/ambience.dart';
import 'package:roag/terrain.dart';
import 'package:roag/weather.dart';

void main() {
  final t = Terrain(1), w = t.width, h = t.height; // a coastal map
  final clear = Weather.named('clear')!, rain = Weather.named('rain')!;
  Map<String, double> all(double day, Weather sky) => ambientMix(
    t,
    left: 0,
    top: 0,
    right: w - 1,
    bottom: h - 1,
    day: day,
    weather: sky,
  );

  // the window of a given size with the most of one ground in it.
  (int, int) find(Ground g, int size) {
    var best = (0, 0), most = -1;
    for (var y = 0; y + size < h; y += 4) {
      for (var x = 0; x + size < w; x += 4) {
        var c = 0;
        for (var j = 0; j < size; j += 2) {
          for (var i = 0; i < size; i += 2) {
            if (t.at(x + i, y + j) == g) c++;
          }
        }
        if (c > most) (most, best) = (c, (x, y));
      }
    }
    return best;
  }

  test('levels stay within 0..1 and follow time and weather', () {
    for (final d in [.05, .3, .7, .9, 7.3, 17.4, 17.9]) {
      for (final sky in [clear, rain]) {
        for (final v in all(d, sky).values) {
          expect(v, inInclusiveRange(0, 1));
        }
      }
    }
    expect(all(.3, clear)['birds'], greaterThan(all(.9, clear)['birds']!));
    expect(all(.9, clear)['night'], greaterThan(all(.3, clear)['night']!));
    expect(all(.3, clear)['rain'], 0);
    expect(all(.3, rain)['rain'], greaterThan(0));
    expect(all(.3, rain)['birds'], lessThan(all(.3, clear)['birds']!));
    expect(all(17.9, clear)['night'], 0); // no insects in winter
    expect(all(17.3, clear)['wind'], greaterThan(all(7.3, clear)['wind']!));
  });

  test('what is on screen decides shore and river', () {
    final (bx, by) = find(Ground.beach, 16);
    final (fx, fy) = find(Ground.forest, 16);
    Map<String, double> at(int x, int y) => ambientMix(
      t,
      left: x,
      top: y,
      right: x + 15,
      bottom: y + 15,
      day: .3,
      weather: clear,
    );
    expect(at(bx, by)['shore'], greaterThan(at(fx, fy)['shore']!));
    expect(at(fx, fy)['birds'], greaterThan(at(bx, by)['birds']!));
  });
}
