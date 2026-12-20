import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/growth.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  test('far hamlets take on a trade from their land over the days', () {
    final t = Terrain(36);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    t.elevation.fillRange(0, t.elevation.length, 0);
    t.props.clear();
    // a forest in the east and a lake in the south.
    for (var y = 36; y < 52; y++) {
      for (var x = 86; x < 100; x++) {
        if ((x + y) % 3 != 0) t.ground[t.index(x, y)] = Ground.forest;
      }
    }
    for (var y = 76; y < 84; y++) {
      for (var x = 40; x < 60; x++) {
        t.ground[t.index(x, y)] = Ground.lake;
      }
    }
    final town = Town(t)..now = 1;
    for (var k = 0; k < 8; k++) {
      town.raise(40 + k % 4 * 3, 40 + k ~/ 4 * 3);
    }
    town
      ..raise(90, 43) // woodcutters
      ..raise(93, 43)
      ..raise(45, 72) // fishers
      ..raise(48, 72)
      ..raise(20, 60) // a farmstead on open meadow
      ..raise(17, 60);
    final d = Details(town);
    List<Detail> at(double day) => [
      for (final g in Growth(d, (town..now = day).now).items)
        if (g.kind == Kind.growth && g.variant >= 30 && g.variant <= 32) g,
    ];
    expect(at(1.5), isEmpty);
    final grown = at(8);
    String? near(int x0, int y0) => grown
        .where((g) => (g.x - x0).abs() <= 3 && (g.y - y0).abs() <= 3)
        .map((g) => g.variant)
        .fold<String?>(null, (a, v) => a ?? '$v');
    expect(near(91, 43), '31');
    expect(near(46, 72), '30');
    expect(near(18, 60), '32');
    // the town itself stays as it is.
    expect(grown.where((g) => g.x >= 38 && g.x <= 52 && g.y <= 45), isEmpty);
  });
}
