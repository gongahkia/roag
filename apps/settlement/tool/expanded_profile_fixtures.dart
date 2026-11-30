import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

void main() {
  test('profile actual procedural unlocks to both map limits', () {
    final out = Directory(Platform.environment['EXPANDED_PROFILE_OUT']!)
      ..createSync(recursive: true);
    final stages = <Object>[];
    final dense = Platform.environment['DENSE_PROFILE_INPUT']!;
    for (final family in ['generated', 'dense']) {
      final r = family == 'generated'
          ? WorldDraft(
              '202',
              EnvironmentPreset.plains,
              PlayMode.creative,
            ).createRegion()
          : SettlementRegion.decode(File(dense).readAsStringSync());
      r.setFreeBuild(true);
      r.setSpeed(0);
      var added = 0;
      void capture(String suffix, [int unlockUs = 0]) {
        final w = r.active.colony.world;
        final before = Stopwatch()..start(), save = r.encode();
        final encodeUs = before.elapsedMicroseconds;
        expect(SettlementRegion.decode(save).encode(), save);
        File('${out.path}/$family-$suffix.json').writeAsStringSync(save);
        stages.add({
          'family': family,
          'stage': suffix,
          'width': w.width,
          'height': w.height,
          'cells': w.width * w.height,
          'parcels': w.parcels.length,
          'addedParcels': added,
          'population': r.active.colony.people.length,
          'towns': r.towns.length,
          'villages': r.localFinds
              .where((f) => f.kind == FrontierKind.village)
              .length,
          'unlockUs': unlockUs,
          'encodeUs': encodeUs,
          'saveCharacters': save.length,
        });
      }

      capture('initial');
      for (final side in [LandDirection.east, LandDirection.south]) {
        while (r.active.colony.world.canExpand(side)) {
          final biome = LandParcel.biomes[added % LandParcel.biomes.length];
          expect(r.expansionIssue(biome, direction: side), isNull);
          final watch = Stopwatch()..start();
          expect(r.unlockParcel(biome, direction: side), isTrue);
          final elapsed = watch.elapsedMicroseconds;
          added++;
          capture('parcel-$added', elapsed);
        }
      }
      expect(r.active.colony.world.width, 120);
      expect(r.active.colony.world.height, 110);
      expect(r.active.colony.world.canExpand(LandDirection.east), isFalse);
      expect(r.active.colony.world.canExpand(LandDirection.south), isFalse);
      capture('max');
    }
    File('${out.path}/stages.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(stages));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
