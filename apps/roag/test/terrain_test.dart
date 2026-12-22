import 'dart:math' as math;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/noise.dart';
import 'package:roag/rng.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/terrain_image.dart';

void main() {
  test('hashing is 32-bit and matches known values', () {
    // the web build relies on these staying identical to the VM.
    expect(imul(0xffffffff, 0xffffffff), 1);
    expect(imul(123456789, 987654321), (123456789 * 987654321) & 0xffffffff);
    expect(hash(1, 2, 3, 4), hash(1, 2, 3, 4));
    expect(hash(1, 2, 3, 4), isNot(hash(1, 2, 3, 5)));
  });

  test('cached noise rows match direct sampling across lattice boundaries', () {
    final noise = ValueNoise(42);
    final rows = [
      for (var i = 0; i < 3; i++) NoiseRows(noise, 96, 40, octave: i),
    ];
    final sparkle = NoiseRows(noise, 96, 7, yPeriod: 3);
    for (final y in [0, 1, 2, 3, 4, 11, 39, 40, 41, 80, 7]) {
      final a = rows[0].row(y),
          b = rows[1].row(y),
          c = rows[2].row(y),
          d = sparkle.row(y);
      for (var x = 0; x < 96; x++) {
        expect(
          (a[x] + .5 * b[x] + .25 * c[x]) / 1.75,
          noise.fbm(x / 40, y / 40, octaves: 3),
        );
        expect(d[x], noise.at(x / 7, y / 3));
      }
    }
  });

  test('the same seed always grows the same landscape', () {
    final a = Terrain(42), b = Terrain(42);
    expect(a.ground, b.ground);
    expect(a.props.map((p) => p.sprite), b.props.map((p) => p.sprite));
    expect(
      paintTerrain(Terrain(42, width: 24, height: 18)),
      paintTerrain(Terrain(42, width: 24, height: 18)),
    );
    expect(Terrain(43).ground, isNot(a.ground));
  });

  test('Urizen ground textures are stamped over the painted land', () {
    final masks = parseMasks(
      File('assets/sprites/atlas.json').readAsStringSync(),
    );
    for (final name in [
      'tex-grass-a',
      'tex-sand',
      'tex-stones',
      'tex-wave-a',
    ]) {
      expect(masks[name], hasLength(144));
      expect(masks[name]!.contains(1), isTrue);
    }
    final t = Terrain(42, width: 24, height: 18);
    final plain = paintTerrain(t), textured = paintTerrain(t, masks);
    expect(textured, paintTerrain(t, masks));
    expect(textured, isNot(plain));
  });

  test(
    'worlds are mostly green land, with water and coasts that make sense',
    () {
      var coasts = 0;
      for (var seed = 1; seed <= 12; seed++) {
        final t = Terrain(seed);
        final n = t.width * t.height;
        final green = t.count(Ground.meadow) + t.count(Ground.forest);
        expect(green / n, greaterThan(.35), reason: 'seed $seed');
        final ocean = t.count(Ground.deep) + t.count(Ground.shallows);
        if (t.coastal) {
          coasts++;
          expect(ocean / n, inInclusiveRange(.1, .45), reason: 'seed $seed');
          expect(t.count(Ground.beach), greaterThan(0), reason: 'seed $seed');
        } else {
          expect(ocean, 0, reason: 'seed $seed');
        }
        // every river reaches the sea, a lake or the edge of the map.
        for (final path in t.rivers) {
          final end = path.last, x = end % t.width, y = end ~/ t.width;
          final g = t.ground[end];
          expect(
            g.water ||
                x == 0 ||
                y == 0 ||
                x == t.width - 1 ||
                y == t.height - 1,
            isTrue,
            reason: 'seed $seed',
          );
        }
      }
      expect(coasts, inInclusiveRange(4, 12));
    },
  );

  test('every sprite the landscape uses is in the atlas', () {
    final frames = SpriteAtlas.parseFrames(
      File('assets/sprites/atlas.json').readAsStringSync(),
    );
    final used = {
      for (var seed = 1; seed <= 6; seed++)
        ...Terrain(seed).props.map((p) => p.sprite),
    };
    expect(used.difference(frames.keys.toSet()), isEmpty);
  });

  test('the ground comes out the same painted in any order', () {
    final t = Terrain(42, width: 24, height: 18), whole = paintTerrain(t);
    final (pixels, paintRow) = terrainRows(t);
    for (var i = 3; i < pixels.length; i += 4) {
      if (pixels[i] != 255) fail('a hole at $i before painting');
    }
    final rows = [for (var y = 0; y < 18 * cellPixels; y++) y];
    (rows..shuffle(math.Random(3))).forEach(paintRow);
    expect(pixels, whole);
  });
}
