import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/biome_art.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/world_generation.dart';

void main() {
  test(
    'all 25 approved native terrain and overview crops have runtime bindings',
    () {
      final ledger = jsonDecode(
        File('../../docs/world-builder/sprite-selections/round-06-plan.json')
            .readAsStringSync(),
      );
      final frames = jsonDecode(
        File('assets/manifest.json').readAsStringSync(),
      )['frames'];
      final rows = (ledger['sprites'] as List).where(
        (r) => r['tranche'] == 'Wild regions and biome identity',
      );
      expect(rows, hasLength(25));
      expect(BiomeArt.sprites, hasLength(25));
      for (final r in rows) {
        expect(BiomeArt.sprites, contains(r['binding']));
        expect(frames[r['binding']]['id'], r['id']);
        expect(frames[r['binding']]['rect'], r['rect']);
        expect(frames[r['binding']]['footprint'], [1, 1]);
      }
    },
  );
  test(
    'river pieces agree with actual cardinal water; junctions retain water',
    () {
      for (var mask = 0; mask < 16; mask++) {
        var world = Landscape(202, 3, 3, List.filled(9, const Lot()));
        world = world.replace(
          const Cell(1, 1),
          const Lot(terrain: Terrain.water),
        );
        for (final (dx, dy, bit) in [
          (0, -1, 1),
          (1, 0, 2),
          (0, 1, 4),
          (-1, 0, 8),
        ]) {
          if (mask & bit != 0) {
            world = world.replace(
              Cell(1 + dx, 1 + dy),
              const Lot(terrain: Terrain.water),
            );
          }
        }
        final before = jsonEncode(world.toJson());
        final piece = BiomeArt.river(world, const Cell(1, 1));
        expect(
          piece != null,
          [3, 5, 6, 9, 10, 12].contains(mask),
          reason: 'mask $mask',
        );
        if (piece != null) expect(BiomeArt.sprites, contains(piece.$1));
        expect(jsonEncode(world.toJson()), before);
      }
    },
  );
  test('every ground and overview variant is reachable without changing saved terrain', () {
    final seen = <String>{};
    for (final biome in EnvironmentPreset.values) {
      final world = WorldGeneration.create('8621', biome);
      final before = jsonEncode(world.toJson());
      for (final c in world.cells) {
        final ground = BiomeArt.ground(world, c);
        if (ground != null) seen.add(ground);
        final river = BiomeArt.river(world, c);
        if (river != null) seen.add(river.$1);
      }
      for (var v = 0; v < 12; v++) {
        seen.add(BiomeArt.overview(biome, v));
      }
      expect(jsonEncode(world.toJson()), before);
    }
    expect(seen.where((s) => s.startsWith('region-r05')), hasLength(7));
    expect(seen.where((s) => s.startsWith('region-r34')), hasLength(13));
  });
}
