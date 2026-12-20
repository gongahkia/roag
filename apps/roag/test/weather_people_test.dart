import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/residents.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  final t = Terrain(36);
  t.ground.fillRange(0, t.ground.length, Ground.meadow);
  t.elevation.fillRange(0, t.elevation.length, 0);
  t.props.clear();

  Residents town(double day) {
    final town = Town(t)..now = 0;
    for (var y = 30; y < 50; y += 4) {
      for (var x = 30; x < 60; x += 5) {
        town
          ..raise(x, y)
          ..raise(x, y);
      }
    }
    town.now = day;
    final d = Details(town);
    return Residents(town)..sync(d, Growth(d, day).items, day);
  }

  // how many are indoors or waiting on a doorstep, after a while.
  (int, int) settle(Residents r, double day, {double seconds = 60}) {
    for (var k = 0; k < seconds * 10; k++) {
      r.update(.1, .2, day);
    }
    final w = t.width;
    var sheltered = 0;
    for (final p in r.people) {
      if (p.doing == Doing.inside) {
        sheltered++;
        continue;
      }
      if (p.doing == Doing.walk) continue;
      final cell = (p.y / 12).floor() * w + (p.x / 12).floor();
      if (r.town.storeys.containsKey(cell - w)) sheltered++; // under eaves
    }
    return (sheltered, r.people.length);
  }

  test('rain sends people home or under the eaves', () {
    final dry = town(2.3), wet = town(2.3)..wet = 1;
    final (a, n) = settle(dry, 2.3);
    final (b, m) = settle(wet, 2.3);
    expect(n, greaterThan(10));
    expect(b / m, greaterThan(a / n + .2));
  });

  test('a fine evening keeps people out a little later', () {
    // late evening, past most bedtimes on an ordinary night.
    final plain = town(2.735), fine = town(2.735)..fine = 1;
    int out(Residents r) {
      for (var k = 0; k < 400; k++) {
        r.update(.1, .2, 2.735);
      }
      return r.people.where((p) => p.doing != Doing.inside).length;
    }

    expect(out(fine), greaterThan(out(plain)));
  });
}
