import 'dart:ui';

import 'rng.dart';
import 'terrain.dart';

/// dawn 0–.1, day .1–.65, dusk .65–.75, night .75–1.
class Daylight {
  Daylight(double day, [this.landscape = Landscape.temperate])
    : f = day - day.floorToDouble();

  final double f;
  final Landscape landscape;

  // leave full daylight white so the materials show their own colours.
  Color get tint {
    const white = 0xffffffff;
    if (f >= .1 && f <= .65) return const Color(white);
    final (dawn, dusk, twilight, night) = switch (landscape) {
      Landscape.temperate => const (
        0xfff2cab6,
        0xfffac2a2,
        0xff9890c0,
        0xff6c7cb0,
      ),
      Landscape.tropicalCoast => const (
        0xffffdcc0,
        0xffff9f86,
        0xffa583c4,
        0xff6f82ba,
      ),
      Landscape.mistyMarsh => const (
        0xffe6d8c8,
        0xffe8b0a4,
        0xff8f8fb4,
        0xff667fa0,
      ),
      Landscape.terracedHills => const (
        0xffffd8c4,
        0xffffb49a,
        0xffa08cc0,
        0xff7080b4,
      ),
      Landscape.volcanicIsland => const (
        0xffffd0b4,
        0xffff8f70,
        0xff9c78ac,
        0xff7672a8,
      ),
      Landscape.autumnWoodland => const (
        0xffffd9a8,
        0xffffb27a,
        0xffa98bb0,
        0xff7678a6,
      ),
      Landscape.tundra => const (
        0xffd0e2ff,
        0xffedbedb,
        0xff929ed2,
        0xff6388ae,
      ),
      Landscape.desert => const (
        0xffffd99b,
        0xffff9b72,
        0xffb57ca7,
        0xff8277ab,
      ),
      Landscape.mushroomForest => const (
        0xffffd4ba,
        0xffffae98,
        0xffb784af,
        0xff856aa1,
      ),
      Landscape.crystalHighlands => const (
        0xffc8fcfa,
        0xffdeb3ff,
        0xff9692e5,
        0xff7479ca,
      ),
    };
    Color mix(int a, int b, double start) =>
        Color.lerp(Color(a), Color(b), (f - start) / .05)!;
    if (f < .05) return mix(night, dawn, 0);
    if (f < .1) return mix(dawn, white, .05);
    if (f < .7) return mix(white, dusk, .65);
    if (f < .75) return mix(dusk, twilight, .7);
    if (f < .8) return mix(twilight, night, .75);
    return Color(night);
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
