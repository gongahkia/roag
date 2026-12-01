import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/ecological_terrain.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/prepared_terrain.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';
import 'package:roag_settlement/world_generation.dart';

import 'surface_presets_test.dart' show reachable;

const landscapeSeeds = ['-193', '0', '11', '73', '202', 'forest ridge', '山と川'];

Landscape ecology(String seed, EnvironmentPreset preset) =>
    WorldGeneration.create(seed, preset, ecological: true);

void main() {
  test('ecological starts repeat, have buildable openings and round trip across presets', () {
    for (final preset in EnvironmentPreset.values) {
      final signatures = <String>{};
      for (final seed in landscapeSeeds) {
        final w = ecology(seed, preset), saved = w.encode();
        expect(w.generation!.ecological, isTrue);
        expect(ecology(seed, preset).encode(), saved);
        expect(Landscape.decode(saved).encode(), saved);
        expect(w.activePaths.length, greaterThanOrEqualTo(8));
        expect(w.at(const Cell(2, 14)).terrain.buildable, isTrue);
        if (preset.newFrontier) {
          final old = WorldGeneration.create(seed, preset);
          expect(w.toJson()['lots'], old.toJson()['lots']);
        } else {
          expect(evaluate(w, Tool.cottage, const Cell(2, 14)).valid, isTrue);
        }
        signatures.add(w.lots.map((l) => l.terrain.index).join());
      }
      expect(signatures.length, greaterThan(4), reason: preset.label);
    }
  });

  test(
    'wooded, wet and exposed landscapes have different cover on matched fields',
    () {
      int count(EnvironmentPreset preset, Terrain terrain) =>
          landscapeSeeds.fold(
            0,
            (n, seed) =>
                n +
                ecology(
                  seed,
                  preset,
                ).lots.where((l) => l.terrain == terrain).length,
          );
      expect(
        count(EnvironmentPreset.woodlands, Terrain.forest),
        greaterThan(count(EnvironmentPreset.plains, Terrain.forest)),
      );
      expect(
        count(EnvironmentPreset.pineUplands, Terrain.rock),
        greaterThan(count(EnvironmentPreset.woodlands, Terrain.rock)),
      );
      expect(
        count(EnvironmentPreset.tundra, Terrain.forest),
        lessThan(count(EnvironmentPreset.woodlands, Terrain.forest)),
      );
      expect(
        count(EnvironmentPreset.wetlands, Terrain.marsh),
        greaterThan(count(EnvironmentPreset.river, Terrain.marsh)),
      );
      for (final seed in landscapeSeeds) {
        final fields = TerrainFields(seedNumber(seed));
        expect(
          (fields.sample(const Cell(20, 15), waterDistance: 1)).moisture,
          greaterThanOrEqualTo(fields.sample(const Cell(20, 15)).moisture),
        );
      }
    },
  );

  test('the primary river crosses unlike parcels as one connected channel', () {
    for (final seed in landscapeSeeds) {
      final r = WorldDraft(
        seed,
        EnvironmentPreset.river,
        PlayMode.creative,
      ).createRegion(ecologicalTerrain: true);
      final fields = TerrainFields(seedNumber(seed));
      for (final direction in [LandDirection.north, LandDirection.south]) {
        expect(
          r.unlockParcel(EnvironmentPreset.woodlands, direction: direction),
          isTrue,
        );
      }
      final w = r.active.colony.world;
      final connected = reachable(
        w,
        Cell(fields.channel(w.top), w.top),
        (c) => w.at(c).terrain == Terrain.water,
      );
      for (var row = w.top; row < w.bottom; row++) {
        expect(connected, contains(Cell(fields.channel(row), row)));
      }
      final bank = fields.channel(15);
      final east = bank + fields.channelWidth(15);
      expect(w.at(Cell(bank - 1, 15)).terrain, Terrain.ground);
      expect(w.at(Cell(east, 15)).terrain, Terrain.ground);
      expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    }
  });

  test('prepared and on-demand fields agree for every orientation and target biome', () async {
    final region = const WorldDraft(
      '202',
      EnvironmentPreset.honeywoodGlades,
      PlayMode.creative,
    ).createRegion(ecologicalTerrain: true);
    final w = region.active.colony.world;
    final fields = await PreparedTerrain.generate(
      region.geography,
      ecological: true,
    );
    expect(fields.fieldBytes, lessThan(256 * 1024));
    expect(
      fields.foundingLand(region.geography.sites.first)!.encode(),
      w.encode(),
    );
    for (final direction in LandDirection.values) {
      for (final biome in LandParcel.biomes) {
        final cached = ParcelTerrain.generate(
          w,
          biome,
          direction: direction,
          ecologicalFields: fields.ecologyFor(w),
        );
        expect(
          cached.map((lot) => lot.terrain),
          ParcelTerrain.generate(
            w,
            biome,
            direction: direction,
          ).map((lot) => lot.terrain),
        );
        expect(cached.where((l) => l.terrain.buildable), isNotEmpty);
      }
    }
    final legacy = WorldGeneration.create(
      '202',
      EnvironmentPreset.honeywoodGlades,
    );
    expect(legacy.generation!.ecological, isFalse);
    expect(
      ParcelTerrain.generate(
        legacy,
        EnvironmentPreset.wetlands,
      ).map((l) => l.terrain),
      ParcelTerrain.generate(
        legacy,
        EnvironmentPreset.wetlands,
        ecologicalFields: fields.ecologyFor(w),
      ).map((l) => l.terrain),
    );
  });
}
