import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/landmarks.dart';
import 'package:roag/save.dart';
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
  void row(int x, int y, List<int> heights) {
    for (final (dx, h) in heights.indexed) {
      for (var k = 0; k < h; k++) {
        expect(town.raise(x + dx, y), isTrue);
      }
    }
  }

  Landmark? at(int x, int y) => Details(town).layout.landmarks[t.index(x, y)];

  test('an isolated meadow stack changes with height and surroundings', () {
    for (final kind in [
      null,
      Landmark.farmhouse,
      Landmark.windmill,
      Landmark.watchtower,
      Landmark.bell,
    ]) {
      town.raise(12, 12);
      expect(at(12, 12), kind);
    }
    row(10, 10, [1, 1, 1]);
    expect(at(12, 12), Landmark.clock);
    t.ground[t.index(13, 12)] = Ground.shallows;
    expect(at(12, 12), Landmark.lighthouse);
    row(11, 12, [5]);
    expect(at(12, 12), isNull);
    town.lower(11, 12);
    expect(at(12, 12), Landmark.lighthouse);
  });

  test('a church and castle require complete rows and split on edits', () {
    row(0, 0, [2, 4, 2]);
    row(20, 20, [5, 3, 3, 7]);
    final d = Details(town);
    for (final x in [0, 1, 2]) {
      expect(d.layout.landmarks[t.index(x, 0)], Landmark.church);
    }
    for (final x in [20, 21, 22, 23]) {
      expect(d.layout.landmarks[t.index(x, 20)], Landmark.castle);
    }
    expect(
      d.items.where((d) => d.kind == Kind.belfry || d.kind == Kind.chimney),
      isEmpty,
    );
    town.lower(21, 20);
    expect(at(20, 20), isNot(Landmark.castle));
    town.raise(3, 0);
    expect(at(1, 0), isNot(Landmark.church));
  });

  test(
    'an aqueduct leaves open water and disappears when either bank falls',
    () {
      for (var x = 1; x <= 3; x++) {
        t.ground[t.index(x, 5)] = Ground.shallows;
      }
      row(0, 5, [3, 0, 0, 0, 3]);
      final d = Details(town);
      expect(d.layout.landmarks.values, everyElement(Landmark.aqueduct));
      expect(d.items.where((e) => e.kind == Kind.aqueduct), hasLength(3));
      expect(d.jetties, isEmpty);
      expect(town.storeys, hasLength(2));
      town.lower(0, 5);
      expect(
        Details(town).layout.landmarks.values,
        isNot(contains(Landmark.aqueduct)),
      );
      town.raise(0, 5);
      town.raise(2, 5);
      expect(at(2, 5), Landmark.boathouse);
      expect(at(4, 5), isNot(Landmark.aqueduct));
      town.lower(2, 5);
      expect(at(4, 5), Landmark.aqueduct);
    },
  );

  test('frontages follow connected paths, courtyards and jetties', () {
    row(10, 10, [1]);
    row(12, 10, [3]);
    expect(at(10, 10), Landmark.shop);
    town.lower(12, 10);
    expect(at(10, 10), isNull);
    row(20, 10, [2, 2, 2]);
    row(20, 11, [1, 0, 1]);
    expect(at(21, 10), Landmark.market);
    row(30, 10, [2, 2]);
    t.ground[t.index(30, 11)] = Ground.lake;
    expect(at(31, 10), Landmark.warehouse);
    t.ground[t.index(30, 11)] = Ground.meadow;
    expect(at(31, 10), isNot(Landmark.warehouse));
  });

  const frontages = {
    Landmark.bakery: [1, 2, 1],
    Landmark.blacksmith: [1, 3, 1],
    Landmark.inn: [2, 3, 2],
    Landmark.library: [3, 2, 3],
    Landmark.schoolhouse: [2, 1, 2],
    Landmark.theatre: [2, 3, 3, 2],
    Landmark.courthouse: [3, 4, 3],
    Landmark.guildHall: [4, 3, 4],
    Landmark.teaHouse: [1, 2, 3],
    Landmark.pottery: [3, 1, 1, 3],
    Landmark.museum: [2, 3, 4, 3, 2],
  };

  test('shared buildings form and split in every landscape', () async {
    final atlas = await SpriteAtlas.load();
    addTearDown(atlas.image.dispose);
    for (final landscape in Landscape.values) {
      final land = Terrain(42, width: 68, height: 16, landscape: landscape);
      land.ground.fillRange(0, land.ground.length, Ground.meadow);
      land.props.clear();
      town = Town(land);
      final expected = <int, Landmark>{};
      for (final (j, e) in frontages.entries.indexed) {
        final x = j * 6;
        row(x, 7, e.value);
        for (var dx = 0; dx < e.value.length; dx++) {
          expected[land.index(x + dx, 7)] = e.key;
        }
        town.raise(x + e.value.length, 7);
        expect(Details(town).layout.landmarks.values, isNot(contains(e.key)));
        town.lower(x + e.value.length, 7);
      }
      final details = Details(town);
      expect(details.layout.landmarks, expected, reason: landscape.name);
      final scene = recordScene(town, atlas, details);
      addTearDown(scene.dispose);
      expect(scene.chimneys[7], hasLength(4)); // two of them the potters'
      expect(scene.motion[7]!.single.kind, Landmark.schoolhouse);
      expect(scene.glows[7], hasLength(8));
      for (final i in expected.keys) {
        final height = town.storeys[i]!;
        final keys = scene.windows.map((w) => w.key);
        expect(keys, contains(i * Town.maxStoreys));
        if (height > 1) {
          expect(keys, isNot(contains(i * Town.maxStoreys + height - 1)));
        }
      }
    }
  });

  test('a single edit changes the building and water sites take priority', () {
    row(4, 7, [1, 2, 1]);
    expect(at(5, 7), Landmark.bakery);
    town.raise(5, 7);
    expect(at(5, 7), Landmark.blacksmith);
    town.lower(5, 7);
    expect(at(5, 7), Landmark.bakery);
    t.ground[t.index(5, 8)] = Ground.river;
    expect(at(5, 7), Landmark.watermill);
    expect(at(4, 7), isNot(Landmark.bakery));
    row(13, 7, [3, 2, 3, 0, 3]);
    t.ground[t.index(16, 7)] = Ground.lake;
    expect(at(15, 7), Landmark.aqueduct);
    expect(at(13, 7), isNot(Landmark.library));
  });

  const shapes = [
    [1, 2, 2, 1],
    [2, 4, 4, 2],
    [1, 1, 2],
    [2, 1, 1, 2],
    [1, 4, 1],
    [1, 3, 3, 1],
  ];
  const regional = {
    Landscape.temperate: [
      Landmark.greenhouse,
      Landmark.townHall,
      Landmark.vineyard,
      Landmark.waterGarden,
      Landmark.clockworkWorkshop,
      Landmark.honeyHouse,
    ],
    Landscape.tundra: [
      Landmark.bathhouse,
      Landmark.mountainLodge,
      Landmark.icehouse,
      Landmark.timberLonghouse,
      Landmark.hearthHall,
      Landmark.smokehouse,
    ],
    Landscape.desert: [
      Landmark.oasisPavilion,
      Landmark.domedPalace,
      Landmark.windcatcher,
      Landmark.caravanserai,
      Landmark.minaret,
      Landmark.spiceHouse,
    ],
    Landscape.mushroomForest: [
      Landmark.mushroomLibrary,
      Landmark.lanternTree,
      Landmark.hollowStumpInn,
      Landmark.glowcapNursery,
      Landmark.sporeTower,
      Landmark.potionBrewery,
    ],
    Landscape.crystalHighlands: [
      Landmark.crystalObservatory,
      Landmark.crystalCathedral,
      Landmark.floatingShrine,
      Landmark.geodeHall,
      Landmark.prismTower,
      Landmark.jeweller,
    ],
    Landscape.autumnWoodland: [
      Landmark.ciderMill,
      Landmark.harvestHall,
      Landmark.woodcuttersYard,
      Landmark.orchardCourt,
      Landmark.treetopLookout,
      Landmark.weaversMill,
    ],
    Landscape.tropicalCoast: [
      Landmark.fruitPavilion,
      Landmark.islandHall,
      Landmark.netLoft,
      Landmark.lagoonBaths,
      Landmark.pearlTower,
      Landmark.boatHall,
    ],
    Landscape.mistyMarsh: [
      Landmark.ferryInn,
      Landmark.lilyHall,
      Landmark.reedYard,
      Landmark.frogPond,
      Landmark.heronTower,
      Landmark.lanternMaker,
    ],
    Landscape.terracedHills: [
      Landmark.riceBarn,
      Landmark.hillTemple,
      Landmark.bambooWorkshop,
      Landmark.blossomCourt,
      Landmark.pagoda,
      Landmark.noodleHouse,
    ],
    Landscape.volcanicIsland: [
      Landmark.glassworks,
      Landmark.emberHall,
      Landmark.obsidianYard,
      Landmark.hotSprings,
      Landmark.beaconTower,
      Landmark.foundry,
    ],
  };

  test(
    'the saved landscape chooses each local frontage, including mirrored rows',
    () async {
      final atlas = await SpriteAtlas.load();
      addTearDown(atlas.image.dispose);
      for (final landscape in Landscape.values) {
        // override the seed's default as when restoring an older town.
        final land = Terrain(42, width: 37, height: 16, landscape: landscape);
        land.ground.fillRange(0, land.ground.length, Ground.meadow);
        land.props.clear();
        town = Town(land);
        final expected = <int, Landmark>{};
        final kinds = regional[landscape]!;
        for (final (j, heights) in shapes.indexed) {
          final x = j * 5;
          row(x, 7, heights);
          for (var dx = 0; dx < heights.length; dx++) {
            expected[land.index(x + dx, 7)] = kinds[j];
          }
        }
        row(34, 7, [2, 1, 1]);
        for (var x = 34; x < 37; x++) {
          expected[land.index(x, 7)] = kinds[2];
        }
        final raw = WorldSave(
          1,
          1,
          false,
          {
            for (final e in town.storeys.entries.toList().reversed)
              e.key: (e.value, 0.0),
          },
          {},
          {},
          landscape: landscape,
        ).encode();
        final restored = Town(land);
        WorldSave.decode(raw, restored, 4).restore(restored);
        expect(restored.storeys, town.storeys);
        final details = Details(restored);
        final local = Map.of(details.layout.landmarks)
          ..removeWhere((_, kind) => kind.landscape == null);
        expect(local, expected, reason: landscape.name);
        final scene = recordScene(restored, atlas, details);
        addTearDown(scene.dispose);
        if (landscape == Landscape.temperate) {
          expect(scene.motion[7]!.map((m) => m.kind), [
            Landmark.townHall,
            Landmark.clockworkWorkshop,
          ]);
        }
        if (landscape == Landscape.tundra) {
          expect(scene.chimneys[7], hasLength(4));
          expect(scene.glows[7], hasLength(3));
        }
        if (landscape == Landscape.mushroomForest) {
          expect(scene.motion[7]!.single.kind, Landmark.sporeTower);
          expect(scene.glows[7], hasLength(11));
          expect(scene.glows[7]!.every((g) => !g.cool), isTrue);
        }
        if (landscape == Landscape.crystalHighlands) {
          expect(scene.motion[7]!.map((m) => m.kind), [
            Landmark.floatingShrine,
            Landmark.prismTower,
            Landmark.floatingShrine,
          ]);
          expect(scene.glows[7], hasLength(11));
          expect(scene.glows[7]!.every((g) => g.cool), isTrue);
        }
        restored.lower(35, 7);
        expect(
          Details(restored).layout.landmarks[land.index(34, 7)]?.landscape,
          isNull,
        );
      }
    },
  );

  test('a waterfront landmark reserves its part of a local frontage', () {
    row(2, 5, [2, 1, 1, 2]);
    expect(at(2, 5), Landmark.waterGarden);
    t.ground[t.index(1, 5)] = Ground.river;
    expect(at(2, 5), Landmark.watermill);
    expect(at(5, 5), isNot(Landmark.waterGarden));
  });

  test('save round trip derives and renders all common landmarks', () async {
    row(51, 47, [2, 0, 0, 0, 3, 0, 0, 0, 4, 0, 0, 0, 5]);
    row(67, 47, [1, 1, 5, 1, 1]);
    row(74, 47, [2, 4, 2]);
    row(51, 55, [5, 3, 3, 5]);
    row(57, 55, [3, 0, 3]);
    t.ground[t.index(58, 55)] = Ground.river;
    for (final x in [64, 66]) {
      t.ground[t.index(x, 55)] = Ground.shallows;
    }
    row(64, 55, [4, 0, 1, 0, 2, 2]);
    t.ground[t.index(69, 56)] = Ground.lake;
    row(73, 54, [2, 2, 2]);
    row(73, 55, [1, 0, 1]);
    row(80, 55, [2]);
    t.ground[t.index(81, 55)] = Ground.river;
    for (final (j, heights) in frontages.values.indexed) {
      row(20 + 6 * j, 65, heights);
    }
    final before = Details(town).layout.landmarks;
    expect(
      before.values.toSet(),
      Landmark.values.where((k) => k.landscape == null).toSet(),
    );
    expect({
      ...before.values,
      ...regional.values.expand((kinds) => kinds),
    }, Landmark.values.toSet());
    final raw = WorldSave(
      1,
      1,
      false,
      {for (final e in town.storeys.entries) e.key: (e.value, 0.0)},
      {},
      {},
    ).encode();
    final restored = Town(t);
    WorldSave.decode(raw, restored, 4).restore(restored);
    final d = Details(restored);
    expect(d.layout.landmarks, before);
    final atlas = await SpriteAtlas.load();
    addTearDown(atlas.image.dispose);
    final scene = recordScene(restored, atlas, d);
    addTearDown(scene.dispose);
    expect(scene.rows[55], isNotNull);
    final animated = scene.motion.values
        .expand((row) => row)
        .map((m) => m.kind);
    expect(
      animated,
      containsAll([
        Landmark.clock,
        Landmark.shop,
        Landmark.windmill,
        Landmark.watermill,
        Landmark.watchtower,
        Landmark.castle,
      ]),
    );
    expect(animated.where((k) => k == Landmark.castle), hasLength(2));
    expect(scene.beacons, hasLength(1));
    expect(
      scene.glows[55]!.any((r) => r.glass.center == scene.beacons.single.lamp),
      isTrue,
    );
    // the clock face covers the highest window.
    expect(
      scene.windows.where(
        (w) => w.tile.left == 69 * 12 && w.tile.top == 43 * 12,
      ),
      isEmpty,
    );
  });
}
