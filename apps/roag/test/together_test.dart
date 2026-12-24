import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/residents.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  (Town, Residents) settle() {
    final t = Terrain(36), town = Town(t)..now = 0;
    for (var y = 24; y < 70; y += 4) {
      for (var x = 36; x < 92; x += 4) {
        if (t.at(x, y) == Ground.meadow) town.raise(x, y);
      }
    }
    town.now = 5;
    final d = Details(town);
    return (town, Residents(town)..sync(d, Growth(d, 5).items, 5));
  }

  // runs until a table has [seated] people at it.
  Table gather(Residents r, {double from = 5.15}) {
    for (var k = 0; k < 6000; k++) {
      r.update(.1, .1, from + (k % 5000) / 15000);
      for (final o in r.tables) {
        if (o.seated >= 2 && o.alpha == 1) return o;
      }
    }
    fail('nobody gathered');
  }

  test('people share picnics, meals, cards and stories, each in its time', () {
    final (town, r) = settle();
    final crops = {
      for (final d in Growth(Details(town), 5).items)
        if (d.kind == Kind.field) d.y * town.terrain.width + d.x,
    };
    expect(crops, isNotEmpty);
    final seen = <Share>{};
    var small = 0;
    for (var k = 0; k < 1500 * 5; k++) {
      final day = 5 + k / 1500, f = day % 1;
      r.update(.1, .1, day);
      expect(r.tables.length, lessThanOrEqualTo(6));
      for (final o in r.tables) {
        if (o.seated < 2) continue;
        seen.add(o.kind);
        expect(crops.contains(o.cell), isFalse); // never on a field
        if (o.kind == Share.story) expect(f, inInclusiveRange(.5, .81));
      }
      small += r.people.where((p) => p.child && p.doing == Doing.share).length;
      // nobody is left sitting at nothing.
      if (r.tables.isEmpty) {
        expect(r.people.where((p) => p.doing == Doing.share), isEmpty);
      }
    }
    expect(
      seen,
      containsAll([Share.picnic, Share.meal, Share.cards, Share.story]),
    );
    expect(small, greaterThan(0));
  });

  test('rain breaks it up, and so does building there', () {
    final (town, r) = settle();
    gather(r);
    r
      ..wet = 1
      ..update(.1, .1, 5.3);
    expect(r.people.where((p) => p.doing == Doing.share), isEmpty);
    for (var k = 0; k < 20; k++) {
      r.update(.1, .1, 5.3);
    }
    expect(r.tables, isEmpty);

    r.wet = 0;
    final o = gather(r);
    final before = o.seated;
    expect(before, greaterThan(1));
    town.raise(o.cell % town.terrain.width, o.cell ~/ town.terrain.width);
    final d = Details(town);
    r.sync(d, Growth(d, 5.4).items, 5.4);
    expect(o.seated, 0);
  });
}
