import 'dart:math' as math;

import 'residents.dart' show Person;
import 'rng.dart';
import 'seasons.dart';
import 'terrain.dart';
import 'terrain_image.dart' show cellPixels;
import 'weather.dart';

/// a seasonal visitor drawn from the clock (21b, 23b): a skater, a snowman, a
/// bee, a tinted [sprite], or else a dragonfly.
class Visitor {
  Visitor(
    this.x,
    this.y, {
    this.skater,
    required this.facing,
    required this.alpha,
    this.wings = false,
    this.sprite,
    this.tint = 0xffffffff,
    this.size = 12,
    this.antlers = false,
    this.bee = false,
    this.shadow = false,
    this.snowman,
    this.straw = false,
  });
  final double x, y, alpha;
  final Person? skater;
  final int facing;
  final bool wings, antlers, bee, shadow;
  final bool straw; // at work in the rice, in a straw hat (27b)
  final String? sprite;
  final int tint;
  final double size;
  final int? snowman; // a hash that picks its scarf and hat
}

/// skaters glide on frozen lakes near the homes on winter days; dragonflies
/// dart over still water on summer days. Nothing is simulated or saved:
/// where they are follows from the clock.
List<Visitor> seasonalLife({
  required Terrain terrain,
  required List<int> pond,
  required List<Person> people,
  required Seasons season,
  required Weather sky,
  required double night,
  required double clock,
  required double day,
}) {
  if (pond.isEmpty || night > .6) return const [];
  final seed = terrain.seed, w = terrain.width;
  final out = <Visitor>[];
  final light = 1 - night / .6;
  double cx(int i) => (i % w + .5) * cellPixels;
  double cy(int i) => (i ~/ w + .5) * cellPixels;
  if (season.snow >= .5 && sky.snow < .5 && people.isNotEmpty) {
    bool lake(int i) =>
        i >= 0 && i < terrain.ground.length && terrain.ground[i] == Ground.lake;
    final rinks = [
      for (final i in pond)
        if (lake(i) && lake(i - 1) && lake(i + 1) && lake(i - w)) i,
    ];
    final alpha = light * ((season.snow - .5) * 4).clamp(0.0, 1.0);
    for (var k = 0; k < math.min(3, rinks.length); k++) {
      final i = rinks[hash(seed, k, 900) % rinks.length];
      final a = clock * (.45 + .1 * k) + k * 2.1;
      out.add(
        Visitor(
          cx(i) + math.cos(a) * 14,
          cy(i) + math.sin(a) * 5,
          skater: people[hash(seed, k, 901) % people.length],
          facing: -math.sin(a) >= 0 ? 1 : -1,
          alpha: alpha,
        ),
      );
    }
  }
  final summer = season.weights[1];
  if (summer > .6 && sky.rain < .2) {
    final count = math.min(6, math.max(1, pond.length ~/ 4));
    final whole = day.floor();
    for (var k = 0; k < count; k++) {
      final i = pond[hash(seed, whole * 7 + k, 902) % pond.length];
      final t = clock + k * 3.7;
      // hover, then dart: each hop is a new spot near the same water.
      final hop = (t / 2.5).floor(), h = hash(seed, hop, k);
      out.add(
        Visitor(
          cx(i) + (h % 17 - 8) + math.sin(t * 9) * .6,
          cy(i) + ((h >> 5) % 9 - 4) - 4,
          facing: h.isEven ? 1 : -1,
          alpha: light * summer,
          wings: (t * 30).floor().isEven,
        ),
      );
    }
  }
  return out;
}
