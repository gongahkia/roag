import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

void main() {
  test(
    'capture each new landscape before and after normal parcel expansion',
    () {
      final out = Directory(Platform.environment['EXPANDED_PROFILE_OUT']!)
        ..createSync(recursive: true);
      final stages = <Map<String, Object>>[];
      for (final preset in EnvironmentPreset.values.where(
        (p) => p.hasLandscapeVariant,
      )) {
        final r = WorldDraft(
          '202',
          preset,
          PlayMode.creative,
          true,
        ).createRegion(guidedConstruction: true)..setSpeed(0);
        final original = r.active.colony.world;
        void capture(String stage) {
          final w = r.active.colony.world, save = r.encode();
          expect(SettlementRegion.decode(save).encode(), save);
          File('${out.path}/${preset.name}-$stage.json')
              .writeAsStringSync(save);
          stages.add({
            'preset': preset.name,
            'stage': stage,
            'width': w.width,
            'height': w.height,
            'population': r.active.colony.people.length,
            'villages': r.localFinds
                .where((f) => f.kind == FrontierKind.village)
                .length,
            'parcels': w.parcels.length,
          });
        }

        capture('initial');
        var parcel = 0;
        for (final side in [LandDirection.east, LandDirection.south]) {
          while (r.active.colony.world.canExpand(side)) {
            expect(
              r.unlockParcel(
                LandParcel.biomes[parcel % LandParcel.biomes.length],
                direction: side,
              ),
              isTrue,
            );
            parcel++;
          }
        }
        final full = r.active.colony.world;
        expect([full.width, full.height], [120, 110]);
        for (final c in original.cells) {
          expect(full.at(c).terrain, original.at(c).terrain);
          expect(full.biomeAt(c), preset);
        }
        capture('max');
      }
      File('${out.path}/surface-stages.json')
          .writeAsStringSync(jsonEncode(stages));
    },
  );
}
