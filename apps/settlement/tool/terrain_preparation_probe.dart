import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/local_village.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/world_creation.dart';

void main() {
  test('record generation stages and exact explored outcomes', () async {
    final out = Directory(Platform.environment['TERRAIN_PROBE_OUT']!)
      ..createSync(recursive: true);
    final measurements = <Object>[];
    for (final seed in ['202', 'river woods', '17']) {
      final watch = Stopwatch()..start();
      final r = WorldDraft(
        seed,
        EnvironmentPreset.plains,
        PlayMode.creative,
      ).createRegion();
      final creationUs = watch.elapsedMicroseconds;
      var preparationUs = 0;
      if (Platform.environment['TERRAIN_PREPARE'] == '1') {
        watch.reset();
        await r.prepareTerrain();
        preparationUs = watch.elapsedMicroseconds;
      }
      final stages = <Object>[];
      for (final side in LandDirection.values) {
        final world = r.active.colony.world;
        for (final biome in LandParcel.biomes) {
          watch.reset();
          final lots = ParcelTerrain.generate(
            world,
            biome,
            direction: side,
            fields: r.preparedFields(world),
          );
          final terrainUs = watch.elapsedMicroseconds;
          watch.reset();
          final v = VillagePlan.generate(
            world,
            world.adjoining(side, biome),
            lots,
          );
          final villageUs = watch.elapsedMicroseconds;
          v?.stamp(lots, world.adjoining(side, biome));
          File(
            '${out.path}/$seed-${side.name}-${biome.name}.json',
          ).writeAsStringSync(jsonEncode(lots.map((p) => p.toJson()).toList()));
          stages.add({
            'side': side.name,
            'biome': biome.name,
            'terrainUs': terrainUs,
            'villageUs': villageUs,
          });
        }
        watch.reset();
        expect(
          r.unlockParcel(EnvironmentPreset.woodlands, direction: side),
          isTrue,
        );
        stages.add({'unlockUs': watch.elapsedMicroseconds});
      }
      File('${out.path}/$seed-region.json').writeAsStringSync(r.encode());
      measurements.add({
        'seed': seed,
        'creationUs': creationUs,
        'preparationUs': preparationUs,
        'preparedBytes': r.preparedTerrainBytes,
        'stages': stages,
      });
    }
    File('${out.path}/measurements.json')
        .writeAsStringSync(jsonEncode(measurements));
  });
}
