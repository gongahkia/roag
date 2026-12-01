import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/biome_transitions.dart';
import 'package:roag_settlement/build_art.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/terrain_chunks.dart';
import 'package:roag_settlement/world_generation.dart';

Future<BuildArt> artwork() async {
  final codec = await instantiateImageCodec(
    File('assets/images/world-props-atlas.png').readAsBytesSync(),
  );
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  final manifest = jsonDecode(File('assets/manifest.json').readAsStringSync());
  final frames = manifest['runtime_atlas']['frames'] as Map;
  return BuildArt({
    for (final entry in frames.entries)
      entry.key as String: Sprite(
        image,
        srcPosition: Vector2(entry.value[0] * 1.0, entry.value[1] * 1.0),
        srcSize: Vector2(entry.value[2] * 1.0, entry.value[3] * 1.0),
      ),
  });
}

Future<List<int>> raster(
  Landscape scene,
  BuildArt art, {
  TerrainChunks? cache,
  Rect? visible,
  bool blendBiomes = true,
}) async {
  final recorder = PictureRecorder(), canvas = Canvas(recorder);
  canvas.translate(-scene.left * 12.0, -scene.top * 12.0);
  if (visible != null) canvas.clipRect(visible, doAntiAlias: false);
  const background = Color(0xff2e4032);
  canvas.drawPaint(Paint()..color = background);
  final transitions =
      cache?.biomeTransitions ?? (BiomeTransitions()..prepare(scene));
  void paint(Canvas c, Iterable<Cell> cells) {
    for (final p in cells) {
      final lot = scene.at(p);
      art.ground(
        c,
        scene,
        p,
        transition: blendBiomes ? transitions.at(p, lot.terrain) : null,
      );
      if (lot.path) art.road(c, scene, p);
    }
    for (final p in cells) {
      final lot = scene.at(p);
      if (lot.cottage != null) {
        art.cottage(c, scene, p, lot.cottage!, groundOnly: true);
      }
    }
  }

  if (cache?.draw(
        canvas,
        scene,
        art.season,
        background: background,
        visible: visible,
        paintCells: paint,
      ) !=
      true) {
    paint(canvas, scene.cells);
  }
  final picture = recorder.endRecording(),
      image = picture.toImageSync(scene.width * 12, scene.height * 12);
  picture.dispose();
  final bytes = (await image.toByteData(format: ImageByteFormat.rawRgba))!
      .buffer
      .asUint8List()
      .toList();
  image.dispose();
  return bytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('all parcel directions feather both sides of the seam without changing the map', () {
    final world = WorldGeneration.create(
      '202',
      EnvironmentPreset.paintedBadlands,
    );
    final blends = BiomeTransitions();
    for (final direction in LandDirection.values) {
      final parcel = world.adjoining(direction, EnvironmentPreset.tundra);
      final expanded = world.appendParcel(
        parcel,
        List.filled(parcel.width * parcel.height, const Lot()),
      );
      final save = expanded.encode();
      blends.prepare(expanded);
      final (oldEdge, newEdge, depth) = switch (direction) {
        LandDirection.east => (
          const Cell(39, 8),
          const Cell(40, 8),
          const Cell(42, 8),
        ),
        LandDirection.west => (
          const Cell(0, 8),
          const Cell(-1, 8),
          const Cell(-3, 8),
        ),
        LandDirection.south => (
          const Cell(8, 29),
          const Cell(8, 30),
          const Cell(8, 32),
        ),
        LandDirection.north => (
          const Cell(8, 0),
          const Cell(8, -1),
          const Cell(8, -3),
        ),
      };
      expect(
        blends.at(oldEdge, Terrain.ground)?.neighbour,
        EnvironmentPreset.tundra,
      );
      expect(
        blends.at(newEdge, Terrain.forest)?.neighbour,
        EnvironmentPreset.paintedBadlands,
      );
      expect(
        blends.at(depth, Terrain.ground)!.strength,
        lessThan(blends.at(newEdge, Terrain.ground)!.strength),
      );
      expect(blends.at(const Cell(8, 8), Terrain.ground), isNull);
      for (final t in [Terrain.marsh, Terrain.water, Terrain.rock]) {
        expect(blends.at(newEdge, t), isNull);
      }
      final restored = Landscape.decode(save);
      final restoredBlends = BiomeTransitions()..prepare(restored);
      expect(
        restoredBlends.at(newEdge, Terrain.ground),
        blends.at(newEdge, Terrain.ground),
      );
      expect(expanded.encode(), save);
    }
    final same = world.adjoining(LandDirection.east, EnvironmentPreset.plains);
    final plains = WorldGeneration.create('202', EnvironmentPreset.plains);
    blends.prepare(
      plains.appendParcel(
        same,
        List.filled(same.width * same.height, const Lot()),
      ),
    );
    expect(blends.at(const Cell(39, 8), Terrain.ground), isNull);
  });

  test(
    'a new seam repaints the old side beyond the existing one-tile chunk halo',
    () async {
      final art = await artwork(), cache = TerrainChunks();
      final original = Landscape(
        202,
        34,
        22,
        List.filled(34 * 22, const Lot()),
        generation: const GenerationInfo(
          '202',
          EnvironmentPreset.paintedBadlands,
          0,
        ),
      );
      final parcel = original.adjoining(
        LandDirection.east,
        EnvironmentPreset.tundra,
      );
      final expanded = original.appendParcel(
        parcel,
        List.filled(parcel.width * parcel.height, const Lot()),
      );
      const view = Rect.fromLTWH(31 * 12, 4 * 12, 12, 12);
      await raster(original, art, cache: cache, visible: view);
      expect(cache.builds, 1);
      final tinted = await raster(expanded, art, cache: cache, visible: view);
      expect(cache.builds, 2);
      expect(tinted, await raster(expanded, art, visible: view));
      expect(
        tinted,
        isNot(await raster(expanded, art, visible: view, blendBiomes: false)),
      );
      final farEdit = expanded.replace(const Cell(5, 10), const Lot(grass: 1));
      expect(await raster(farEdit, art, cache: cache, visible: view), tinted);
      expect(cache.builds, 2);
      cache.clear();
      art.art.values.first.image.dispose();
    },
  );

  test('lazy patches build only the requested view and refresh an edited off-screen patch when visited', () async {
    final art = await artwork(), cache = TerrainChunks();
    final original = Landscape(202, 70, 45, List.filled(70 * 45, const Lot()));
    const a = Rect.fromLTWH(0, 0, 24, 24), b = Rect.fromLTWH(480, 240, 24, 24);
    Future<void> check(Landscape scene, Rect view) async => expect(
      await raster(scene, art, cache: cache, visible: view),
      await raster(scene, art, visible: view),
    );
    await check(original, a);
    expect(cache.builds, 1);
    final edited = original.replace(
      const Cell(40, 20),
      const Lot(terrain: Terrain.water),
    );
    await check(edited, a);
    expect(cache.builds, 1);
    await check(edited, b);
    expect(cache.builds, 2);
    await check(original, b);
    expect(cache.builds, 3);
    const edgeView = Rect.fromLTWH(0, 192, 24, 24);
    await check(original, edgeView.inflate(12));
    final recorder = PictureRecorder();
    expect(
      cache.drawTile(
        Canvas(recorder),
        const Cell(0, 15),
        const Rect.fromLTWH(0, 187, 12, 12),
        Paint()..color = const Color(0x80ffffff),
      ),
      isTrue,
    );
    recorder.endRecording().dispose();
    cache.clear();
    art.art.values.first.image.dispose();
  });
  test('actual atlas pixels match across negative partial chunks, edits, connectivity, Undo and seasons', () async {
    final art = await artwork(), cache = TerrainChunks();
    final original = Landscape(
      202,
      70,
      45,
      [
        for (var y = -5; y < 40; y++)
          for (var x = -7; x < 63; x++)
            Lot(
              grass: (x + y) % 2,
              terrain: y > 30 ? Terrain.water : Terrain.ground,
              path: y == 15,
              cottage: y == 14 && x % 5 == 0 ? 0 : null,
            ),
      ],
      parcels: const [
        LandParcel.area(
          -7,
          -5,
          70,
          45,
          EnvironmentPreset.wetlands,
          LandDirection.west,
        ),
      ],
    );
    Future<void> check(Landscape world) async => expect(
      await raster(world, art, cache: cache),
      await raster(world, art),
    );
    await check(original);
    final cold = cache.builds;
    await check(original);
    expect(cache.builds, cold);
    expect(cache.hits, cold);
    final edited = original.replace(const Cell(31, 20), const Lot(grass: 1));
    await check(edited);
    expect(cache.builds - cold, lessThan(cold));
    await check(edited.replace(const Cell(31, 15), const Lot()));
    await check(original);
    original.closeRoads({const Cell(4, 15)});
    await check(original);
    original.closeRoads({});
    await check(original);
    for (final season in Season.values) {
      art.season = season;
      await check(original);
    }
    expect(cache.pixelBytes, original.width * original.height * 12 * 12 * 4);
    final coast = Landscape(202, 70, 45, [
      for (var y = 0; y < 45; y++)
        for (var x = 0; x < 70; x++)
          Lot(
            terrain:
                x == 32 && y < 20 || x >= 20 && x <= 50 && y >= 20 && y <= 30
                ? Terrain.water
                : Terrain.ground,
          ),
    ], generation: const GenerationInfo('202', EnvironmentPreset.saltCoast, 0));
    await check(coast);
    final inland = coast.replace(const Cell(32, 10), const Lot());
    expect(coast.oceanWater, contains(const Cell(32, 25)));
    expect(inland.oceanWater, isNot(contains(const Cell(32, 25))));
    final beforeCut = cache.builds;
    await check(inland);
    expect(cache.builds - beforeCut, greaterThan(1));
    cache.clear();
    expect(cache.pixelBytes, 0);
    art.art.values.first.image.dispose();
  });
  test(
    'over-budget maps use the original renderer without retained chunk pixels',
    () {
      final cache = TerrainChunks(), recorder = PictureRecorder();
      final world = Landscape(1, 200, 200, List.filled(40000, const Lot()));
      expect(
        cache.draw(
          Canvas(recorder),
          world,
          Season.summer,
          background: const Color(0xff2e4032),
          paintCells: (_, _) => fail('over-budget callback ran'),
        ),
        isFalse,
      );
      expect(cache.pixelBytes, 0);
      recorder.endRecording().dispose();
    },
  );
}
