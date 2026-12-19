import 'dart:math' as math;
import 'dart:typed_data';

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

/// scanline sampler for a regular grid. Adjacent pixel rows share the same
/// two horizontal interpolations until the next lattice boundary.
class NoiseRows {
  NoiseRows(this.noise, int width, this.period, {this.octave = 0, this.yPeriod})
    : _top = Float64List(width),
      _bottom = Float64List(width),
      _row = Float64List(width);
  final ValueNoise noise;
  final double period;
  final double? yPeriod;
  final int octave;
  late final double _scale = math.pow(2.03, octave).toDouble();
  Float64List _top, _bottom;
  final Float64List _row;
  int? _last;

  void _fill(Float64List line, int y) {
    var xi = -1;
    double a = 0, b = 0;
    for (var x = 0; x < line.length; x++) {
      final at = x / period * _scale + octave * 17.31;
      final i = at.floor();
      if (i != xi) {
        a = i == xi + 1 && xi >= 0 ? b : noise._lattice(i, y);
        b = noise._lattice(i + 1, y);
        xi = i;
      }
      line[x] = a + (b - a) * ValueNoise._fade(at - i);
    }
  }

  Float64List row(int y) {
    final at = y / (yPeriod ?? period) * _scale - octave * 9.73;
    final i = at.floor();
    if (_last != i) {
      if (_last == i - 1) {
        final swap = _top;
        _top = _bottom;
        _bottom = swap;
      } else {
        _fill(_top, i);
      }
      _fill(_bottom, i + 1);
      _last = i;
    }
    final v = ValueNoise._fade(at - i);
    final top = _top, bottom = _bottom, line = _row;
    for (var x = 0; x < line.length; x++) {
      line[x] = top[x] + (bottom[x] - top[x]) * v;
    }
    return line;
  }
}
