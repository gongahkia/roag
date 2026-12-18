import 'rng.dart';

/// smooth value noise; arithmetic only, so results match across platforms.
class ValueNoise {
  ValueNoise(this.seed);
  final int seed;

  double _lattice(int x, int y) => hash01(seed, x, y);

  static double _fade(double t) => t * t * t * (t * (t * 6 - 15) + 10);

  double at(double x, double y) {
    final xf = x.floorToDouble(), yf = y.floorToDouble();
    final xi = xf.toInt(), yi = yf.toInt();
    final u = _fade(x - xf), v = _fade(y - yf);
    final a = _lattice(xi, yi), b = _lattice(xi + 1, yi);
    final c = _lattice(xi, yi + 1), d = _lattice(xi + 1, yi + 1);
    final top = a + (b - a) * u, bottom = c + (d - c) * u;
    return top + (bottom - top) * v;
  }

  /// fractal sum in [0, 1].
  double fbm(double x, double y, {int octaves = 5, double gain = .5}) {
    var sum = 0.0, amp = 1.0, norm = 0.0, f = 1.0;
    for (var i = 0; i < octaves; i++) {
      // offset each octave so lattice points do not line up.
      sum += amp * at(x * f + i * 17.31, y * f - i * 9.73);
      norm += amp;
      amp *= gain;
      f *= 2.03;
    }
    return sum / norm;
  }
}
