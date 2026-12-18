// 32-bit integer hashing that gives identical results on the Dart VM and on
// the web, where ints are doubles and large products lose precision.

int imul(int a, int b) {
  final ah = (a >> 16) & 0xffff, al = a & 0xffff;
  final bh = (b >> 16) & 0xffff, bl = b & 0xffff;
  return (al * bl + (((ah * bl + al * bh) & 0xffff) << 16)) & 0xffffffff;
}

int mix(int h) {
  h &= 0xffffffff;
  h = imul(h ^ (h >> 16), 0x85ebca6b);
  h = imul(h ^ (h >> 13), 0xc2b2ae35);
  return (h ^ (h >> 16)) & 0xffffffff;
}

/// stable hash of up to three coordinates.
int hash(int seed, int x, [int y = 0, int z = 0]) => mix(
  (seed & 0xffffffff) ^
      imul(x & 0xffffffff, 0x27d4eb2d) ^
      imul(y & 0xffffffff, 0x165667b1) ^
      imul(z & 0xffffffff, 0x9e3779b1),
);

/// hash mapped to [0, 1).
double hash01(int seed, int x, [int y = 0, int z = 0]) =>
    hash(seed, x, y, z) / 4294967296.0;

class Rng {
  Rng(int seed) : _state = seed & 0xffffffff;
  int _state;
  int next() => _state = mix(_state + 0x9e3779b9);
  double nextDouble() => next() / 4294967296.0;
  int nextInt(int max) => next() % max;
}
