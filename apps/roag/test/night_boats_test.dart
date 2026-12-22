import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/harbour.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  test('lantern boats moor on open water by fishing hamlets only', () {
    final t = Terrain(1);
    final town = Town(t);
    for (var y = 44; y < 54; y += 3) {
      for (var x = 54; x < 68; x += 3) {
        if (town.buildable(x, y) && !t.at(x, y).water) town.raise(x, y);
      }
    }
    expect(Harbour(Details(town)).nightBoats, isEmpty); // no fishers yet
    // a far shore hamlet: fishers (as in the 20b screenshot).
    town
      ..raise(55, 28)
      ..raise(55, 28)
      ..raise(57, 28);
    final d = Details(town);
    expect(d.trades.values, contains(0));
    final boats = Harbour(d).nightBoats;
    expect(boats, isNotEmpty);
    expect(boats.length, lessThanOrEqualTo(3));
    for (final i in boats) {
      expect(d.fishingWater, contains(i));
      final x = i % t.width, y = i ~/ t.width;
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          expect(t.at(x + dx, y + dy).water, isTrue); // room to drift
        }
      }
    }
  });

  test('a fishing hamlet on a small lake still gets a boat', () {
    // a lake just big enough for a few boats, over many seeds.
    for (var seed = 1; seed <= 12; seed++) {
      final t = Terrain(seed);
      t.ground.fillRange(0, t.ground.length, Ground.meadow);
      for (var y = 20; y < 24; y++) {
        for (var x = 30; x < 34; x++) {
          t.ground[t.index(x, y)] = Ground.lake;
        }
      }
      final town = Town(t);
      for (var x = 60; x < 72; x += 3) {
        town.raise(x, 60);
      }
      town
        ..raise(30, 18)
        ..raise(32, 18);
      final d = Details(town);
      expect(d.trades.values, contains(0));
      expect(Harbour(d).nightBoats, isNotEmpty, reason: 'seed $seed');
    }
  });
}
