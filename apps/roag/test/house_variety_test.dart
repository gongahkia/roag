import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/scene.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a block\'s shape picks its windows and doors', () async {
    final t = Terrain(36);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
    final town = Town(t)..now = 2;
    void build(int x, int y, int h) {
      for (var k = 0; k < h; k++) {
        town.raise(x, y);
      }
    }

    for (var y = 6; y < 30; y += 6) {
      for (var x = 6; x < 120; x += 4) {
        // lone on their street, with a lower block behind them.
        build(x, y, 4); // brick towers
        build(x, y - 1, 1);
        build(x, y + 40, 2); // plank cottages
        build(x, y + 39, 1);
      }
    }
    for (var x = 10; x < 16; x++) {
      build(x, 90, 3); // a terrace
    }
    final d = Details(town);
    final atlas = await SpriteAtlas.load();
    addTearDown(atlas.image.dispose);
    final scene = recordScene(town, atlas, d);
    addTearDown(scene.dispose);
    int storey(Window w) => w.key % Town.maxStoreys;
    int height(Window w) => town.storeys[w.key ~/ Town.maxStoreys] ?? 0;
    // plain houses only: landmarks keep their own fronts, doors are doors.
    bool plain(Window w) {
      final i = w.key ~/ Town.maxStoreys;
      return !d.layout.landmarks.containsKey(i) &&
          !(storey(w) == 0 && d.layout.doors.contains(i));
    }

    final towers = scene.windows
        .where((w) => w.row < 30 && height(w) == 4 && plain(w))
        .toList();
    expect(towers.where((w) => storey(w) == 3), isNotEmpty);
    for (final w in towers) {
      // arched windows down a lone tower, an attic light at the top.
      expect(w.sprite, storey(w) == 3 ? 'wall-r03-c017' : 'wall-r03-c014');
    }
    final cottages = scene.windows
        .where((w) => w.row >= 46 && w.row < 70 && height(w) == 2 && plain(w))
        .toList();
    expect(cottages, isNotEmpty);
    for (final w in cottages) {
      expect(w.sprite, 'wall-r04-c009'); // shutters
    }
    // the terrace's middle storey shares one window sprite along the run.
    final terrace = scene.windows
        .where((w) => w.row == 90 && storey(w) == 1 && plain(w))
        .map((w) => w.sprite)
        .toSet();
    expect(terrace, hasLength(1));
  });
}
