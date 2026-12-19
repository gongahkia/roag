import 'package:flutter_test/flutter_test.dart';
import 'package:roag/architecture.dart';
import 'package:roag/details.dart';
import 'package:roag/scene.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t = Terrain(1);
  late Town town;
  setUp(() {
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    town = Town(t);
  });

  House house(int x, int y) => TownLayout(town).houses[t.index(x, y)]!;

  test('a pair joins, splits into alternating fronts and rejoins', () {
    town
      ..raise(1, 0)
      ..raise(0, 0);
    final pair = house(0, 0);
    expect(pair.wide, isTrue);
    expect(house(1, 0).origin, pair.origin);
    expect(house(1, 0).colour, pair.colour);
    town.raise(2, 0);
    expect(
      [for (var x = 0; x < 3; x++) house(x, 0).roof],
      [Roof.gable, Roof.dormer, Roof.gable],
    );
    town.lower(2, 0);
    expect(house(1, 0).colour, pair.colour);
    expect(house(1, 0).wide, isTrue);
    t.ground[0] = Ground.shallows;
    expect(house(1, 0).wide, isFalse);
    expect(house(0, 0).wide, isFalse);
  });

  test(
    'manor roof shares one origin on both axes until the height changes',
    () {
      town
        ..raise(6, 6)
        ..raise(5, 5)
        ..raise(6, 5)
        ..raise(5, 6);
      final layout = TownLayout(town);
      for (final h in layout.houses.values) {
        expect(h.origin, t.index(5, 5));
        expect(h.roof, Roof.hip);
      }
      expect((house(6, 6).column, house(6, 6).row), (1, 1));
      town.raise(6, 5);
      expect(house(6, 6).roof, Roof.garden);
      expect(house(5, 5).roof, Roof.garden);
      expect(
        Details(town).items
            .where((e) => e.kind == Kind.chimney && e.variant == 1),
        isEmpty,
      );
      town.lower(6, 5);
      expect(house(6, 6).roof, Roof.hip);
    },
  );

  test('the coast takes precedence over density and styles stay local', () {
    town
      ..raise(7, 7)
      ..raise(20, 20);
    final before = house(20, 20);
    expect(house(7, 7).area, Neighbourhood.rural);
    for (var x = 5; x <= 9; x++) {
      town.raise(x, 5);
    }
    expect(house(7, 7).area, Neighbourhood.centre);
    t.ground[t.index(9, 9)] = Ground.deep;
    expect(house(7, 7).area, Neighbourhood.coast);
    final after = house(20, 20);
    expect(
      (after.area, after.roof, after.colour),
      (before.area, before.roof, before.colour),
    );
  });

  test('courtyard entrance follows the front and leaves the path open', () {
    town
      ..raise(9, 10)
      ..raise(11, 10)
      ..raise(10, 9);
    final d = Details(town);
    expect(d.paths, contains(t.index(10, 10)));
    expect(d.items.singleWhere((e) => e.kind == Kind.arch).y, 10);
    expect(d.items.where((e) => e.kind == Kind.line), isEmpty);
    town.raise(10, 11);
    expect(Details(town).items.singleWhere((e) => e.kind == Kind.arch).y, 11);
    town.raise(10, 10);
    expect(Details(town).items.where((e) => e.kind == Kind.arch), isEmpty);
  });

  test('eight storeys can be picked and lit independently', () async {
    for (var k = 0; k < 8; k++) {
      expect(town.raise(73, 50), isTrue);
    }
    expect(town.raise(73, 50), isFalse);
    expect(town.pick(73 * 12 + 6, 42 * 12 + 6), (x: 73, y: 50, level: 8));
    final atlas = await SpriteAtlas.load();
    addTearDown(atlas.image.dispose);
    final scene = recordScene(town, atlas, Details(town));
    addTearDown(scene.dispose);
    expect(
      scene.windows.map((w) => w.tile.top),
      containsAll([43 * 12.0, 50 * 12.0]),
    );
    expect(
      scene.windows.map((w) => w.key).toSet(),
      hasLength(scene.windows.length),
    );
  });
}
