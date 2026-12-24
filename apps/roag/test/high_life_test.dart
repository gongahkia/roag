import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/high_art.dart';
import 'package:roag/high_life.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  // streets of mixed heights, with steps for terraces and level runs for cats.
  Town village(Landscape land) {
    final t = Terrain(36, landscape: land), town = Town(t)..now = 0;
    for (var y = 20; y < 76; y += 3) {
      for (var x = 30; x < 98; x++) {
        if (x % 9 > 5 || t.at(x, y) != Ground.meadow) continue;
        final high = 1 + (x ~/ 9 + y) % 4 + (x % 9 == 0 ? 1 : 0);
        for (var k = 0; k < high; k++) {
          town.raise(x, y);
        }
      }
    }
    return town;
  }

  Growth grow(Town town, double day) {
    town.now = day;
    return Growth(Details(town), day);
  }

  List<Detail> roofs(Town town, double day) => [
    for (final d in grow(town, day).items)
      if (d.kind == Kind.rooftop) d,
  ];

  List<High> up(
    HighLife life,
    double clock, {
    double night = 0,
    bool fair = true,
    bool cold = false,
  }) => life.now(
    clock: clock,
    night: night,
    fair: fair,
    cold: cold,
    visible: (_, _) => true,
  );

  test('roofs fill in slowly, on some houses, and stay put', () {
    final town = village(Landscape.temperate);
    expect(roofs(town, .5), isEmpty);
    final some = roofs(town, 6), all = roofs(town, 20);
    expect(all.length, greaterThan(some.length));
    expect(all.length, lessThan(town.storeys.length / 3));
    expect(all.map((d) => d.variant).toSet(), {
      roofTerrace,
      roofPiece,
      roofDeck,
    });
    final keys = {for (final d in all) d.key};
    expect(some.every((d) => keys.contains(d.key)), isTrue);
    for (final d in all) {
      expect(roofSeen(town, town.terrain.index(d.x, d.y)), isTrue);
    }
  });

  test('every kind of life turns up, never a crowd', () {
    final town = village(Landscape.temperate), details = Details(town);
    final life = HighLife(details, grow(town, 20).items);
    final seen = <HighKind>{};
    var most = 0;
    for (var c = 0.0; c < 600; c += 1.5) {
      final now = up(life, c);
      seen.addAll(now.map((m) => m.kind));
      final people = now.where(
        (m) => m.kind != HighKind.bird && m.kind != HighKind.cat,
      );
      if (people.length > most) most = people.length;
      for (final m in now) {
        expect(m.alpha, inInclusiveRange(0, 1));
        expect(m.x.isFinite && m.y.isFinite, isTrue);
      }
    }
    expect(
      seen,
      containsAll({
        HighKind.balcony,
        HighKind.terrace,
        HighKind.bird,
        HighKind.cat,
      }),
    );
    expect(most, lessThanOrEqualTo(14));
    // the same moment always looks the same.
    String told(List<High> h) => h.map((m) => '${m.kind} ${m.x} ${m.y}').join();
    expect(told(up(life, 77)), told(up(life, 77)));
  });

  test('rain and night send people in, and bats come out at dusk', () {
    final town = village(Landscape.temperate), details = Details(town);
    final life = HighLife(details, grow(town, 20).items);
    for (var c = 0.0; c < 120; c += 3) {
      final wet = up(life, c, fair: false), dark = up(life, c, night: 1);
      for (final m in [...wet, ...dark]) {
        expect(m.kind, isNot(HighKind.balcony));
        expect(m.kind, isNot(HighKind.terrace));
      }
      expect(wet.where((m) => m.flying), isEmpty);
    }
    final caps = village(Landscape.mushroomForest), d = Details(caps);
    final bats = HighLife(d, grow(caps, 20).items);
    bool any(double night) =>
        [for (var c = 0.0; c < 120; c += 3) ...up(bats, c, night: night)]
            .any((m) => m.kind == HighKind.bird);
    expect(any(0), isFalse);
    expect(any(.5), isTrue);
  });

  test('few windows have a shape at once, and each soon passes', () {
    var shapes = 0, n = 0;
    for (var key = 0; key < 400; key++) {
      for (var c = 0.0; c < 70; c += 7) {
        final u = windowShape(5, key, c);
        n++;
        if (u == null) continue;
        shapes++;
        expect(u, inInclusiveRange(0, 1));
      }
    }
    expect(shapes / n, inInclusiveRange(.03, .15));
  });

  testWidgets('every land furnishes its roofs', (tester) async {
    await tester.runAsync(() async {
      final atlas = await SpriteAtlas.load();
      for (final land in Landscape.values) {
        for (final variant in [roofTerrace, roofPiece, roofDeck]) {
          for (var look = 0; look < 6; look++) {
            final recorder = PictureRecorder(), c = Canvas(recorder);
            drawRooftop(c, atlas, land, 12, 16, look, variant, look % 2.0);
            final image = await recorder.endRecording().toImage(40, 40);
            final bytes = (await image.toByteData())!;
            var inked = 0;
            for (var i = 3; i < bytes.lengthInBytes; i += 4) {
              if (bytes.getUint8(i) > 0) inked++;
            }
            expect(inked, greaterThan(8), reason: '${land.name} $variant');
          }
        }
      }
    });
  });
}
