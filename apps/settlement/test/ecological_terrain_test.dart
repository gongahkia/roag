import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/ecological_terrain.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/prepared_terrain.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';
import 'package:roag_settlement/world_generation.dart';

import 'surface_presets_test.dart' show reachable;
import 'colony_test.dart' show paint;
import 'round2_habitats_test.dart' show until;

const landscapeSeeds = ['-193', '0', '11', '73', '202', 'forest ridge', '山と川'];

Landscape ecology(String seed, EnvironmentPreset preset) =>
    WorldGeneration.create(seed, preset, ecological: true);

void main() {
  test('regional geography places later biomes by terrain and retains opening hubs', () {
    final layouts = <String>{};
    for (final seed in landscapeSeeds) {
      final legacy = RegionalGeography.generate(seed, EnvironmentPreset.plains);
      final region = RegionalGeography.generate(
        seed,
        EnvironmentPreset.plains,
        ecological: true,
      );
      expect(
        RegionalGeography.decode(region.toJson()).toJson(),
        region.toJson(),
      );
      for (final i in [0, 1, 2, 3, 7]) {
        expect(region.sites[i].toJson(), legacy.sites[i].toJson());
      }
      final later = [
        for (final i in [4, 5, 6, 8, 9]) region.sites[i],
      ];
      final upland = later.singleWhere(
        (s) => s.environment == EnvironmentPreset.highlands,
      );
      final wetland = later.singleWhere(
        (s) => s.environment == EnvironmentPreset.wetlands,
      );
      final f = TerrainFields(seedNumber(seed));
      int ruggedness(RegionalSite site) {
        final s = f.sample(Cell(site.x ~/ 8 - 62, site.y ~/ 8 - 62));
        return 2 * s.elevation + s.exposure;
      }

      expect(ruggedness(upland), greaterThanOrEqualTo(ruggedness(wetland)));
      expect(region.path('site-00', wetland.id), isNotNull);
      layouts.add(later.map((site) => site.environment.name).join(','));

      final actual = WorldDraft(
        seed,
        EnvironmentPreset.plains,
      ).createRegion(ecologicalTerrain: true);
      expect(
        actual.geography.sites.take(10).map((s) => s.toJson()),
        region.sites.map((s) => s.toJson()),
      );
    }
    expect(layouts.length, greaterThan(3));
  });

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

  test('seaward parcels extend an ocean mouth and leave buildable shores', () {
    for (final preset in [
      EnvironmentPreset.saltCoast,
      EnvironmentPreset.graniteFjord,
    ]) {
      final r = WorldDraft(
        '202',
        preset,
        PlayMode.creative,
      ).createRegion(ecologicalTerrain: true);
      final original = r.active.colony.world;
      expect(original.oceanWater, isNotEmpty);
      for (var i = 0; i < 2; i++) {
        expect(
          r.unlockParcel(
            EnvironmentPreset.plains,
            direction: LandDirection.north,
          ),
          isTrue,
        );
      }
      final world = r.active.colony.world;
      expect(world.oceanWater, containsAll(original.oceanWater));
      expect(world.oceanWater.any((c) => c.y == world.top), isTrue);
      expect(
        world.cells.any((c) => c.y < 0 && world.at(c).terrain.buildable),
        isTrue,
      );
      expect(world.reachesSea(original.oceanWater.first), isTrue);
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

  test(
    'a new Survival world earns and pays for its first ecological parcel',
    () {
      final r = const WorldDraft(
        '202',
        EnvironmentPreset.river,
        PlayMode.survival,
        true,
      ).createRegion(guidedConstruction: true, ecologicalTerrain: true);
      final c = r.active.colony;
      paint(c, Tool.cottage, const Cell(2, 14), const Cell(5, 14));
      paint(c, Tool.market, const Cell(4, 16));
      paint(c, Tool.workshop, const Cell(6, 16));
      paint(c, Tool.green, const Cell(2, 16));
      paint(c, Tool.garden, const Cell(7, 16));
      until(r, () => r.expansionIssue(EnvironmentPreset.woodlands) == null);
      final before = c.session.money, price = r.parcelPrice;
      expect(r.unlockParcel(EnvironmentPreset.woodlands), isTrue);
      expect(c.session.money, before - price);
      expect(c.world.generation!.ecological, isTrue);
      expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    },
  );

  test(
    'a mixed ecological map stays reproducible at the full region size',
    () async {
      final r = const WorldDraft(
        '202',
        EnvironmentPreset.river,
        PlayMode.creative,
      ).createRegion(ecologicalTerrain: true);
      await r.prepareTerrain();
      final restored = SettlementRegion.decode(r.encode());
      var index = 0;
      for (final side in [LandDirection.west, LandDirection.north]) {
        while (r.active.colony.world.canExpand(side)) {
          final biome = LandParcel.biomes[index++ % LandParcel.biomes.length];
          expect(r.unlockParcel(biome, direction: side), isTrue);
          expect(restored.unlockParcel(biome, direction: side), isTrue);
        }
      }
      final w = r.active.colony.world;
      expect([w.width, w.height], [120, 110]);
      expect(w.parcels.length, 10);
      expect(restored.encode(), r.encode());
      expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    },
  );
}
