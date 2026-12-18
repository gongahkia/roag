import 'dart:ui';

import 'rng.dart';

/// light through the day, from the fraction of the day [f] (0 = start of dawn):
/// dawn 0–.1, day .1–.65, dusk .65–.75, night .75–1.
class Daylight {
  Daylight(double day) : f = day - day.floorToDouble();

  final double f;

  // colour the world is multiplied by: white by day, warm at the edges,
  // a readable blue at night.
  static const _night = Color(0xff6c7cb0);
  static const _keys = <(double, Color)>[
    (0, _night),
    (.05, Color(0xfff2cab6)),
    (.1, Color(0xffffffff)),
    (.65, Color(0xffffffff)),
    (.7, Color(0xfffac2a2)),
    (.75, Color(0xff9890c0)),
    (.8, _night),
    (1, _night),
  ];

  Color get tint {
    for (var k = 1; k < _keys.length; k++) {
      final (b, cb) = _keys[k];
      if (f <= b) {
        final (a, ca) = _keys[k - 1];
        return Color.lerp(ca, cb, (f - a) / (b - a))!;
      }
    }
    return _night;
  }

  /// 0 by day, 1 at night: how strongly lights show.
  double get night {
    if (f < .02) return 1;
    if (f < .09) return 1 - (f - .02) / .07;
    if (f < .66) return 0;
    if (f < .76) return (f - .66) / .1;
    return 1;
  }

  /// where the sun throws shadows: x direction (-1 west .. 1 east), length
  /// factor, and strength (0 at night). Quantised to 24 steps a day.
  (double, double, double) get sun {
    final q = (f * 24).floor() / 24;
    final s = ((q - .05) / .65).clamp(0.0, 1.0);
    final dir = -1 + 2 * s, length = .5 + 1.1 * (2 * s - 1).abs();
    final strength = (1 - Daylight(q).night) * (q < .05 || q > .72 ? .5 : 1);
    return (dir, length, strength);
  }

  /// the next day fraction at which [sun] changes.
  static double nextSunStep(double day) => ((day * 24).floor() + 1) / 24;

  /// whether a window keyed by [key] is lit at fraction [f]: each switches on
  /// some time in the evening and off some time in the night.
  static bool windowLit(int seed, int key, double f) {
    final on = .64 + hash01(seed, key, 81) * .12;
    final off = .86 + hash01(seed, key, 82) * .2; // past 1 means after dawn
    return f >= on ? f < off : f + 1 < off;
  }

  /// window switch times, for working out when lights next change.
  static (double, double) windowTimes(int seed, int key) =>
      (.64 + hash01(seed, key, 81) * .12, .86 + hash01(seed, key, 82) * .2);
}
