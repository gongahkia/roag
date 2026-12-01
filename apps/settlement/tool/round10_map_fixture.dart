import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/district_art.dart';
import 'package:roag_settlement/frontier_life_art.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/world_creation.dart';

void main() {
  test('export native regional overview worlds', () {
    final out = Directory(Platform.environment['ROUND10_OUT']!)
      ..createSync(recursive: true);
    for (final environment in [
      EnvironmentPreset.wetlands,
      EnvironmentPreset.highlands,
    ]) {
      final r = WorldDraft(
        '202',
        environment,
        PlayMode.creative,
      ).createRegion(guidedConstruction: true)..setSpeed(0);
      expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
      File('${out.path}/overview-${environment.name}.json')
          .writeAsStringSync(r.encode());
    }
  });
  final expanded = Platform.environment['EXPANDED_PROFILE_OUT'];
  if (expanded != null) {
    test('export maximum maps with journey districts enabled', () {
      final out = Directory(Platform.environment['ROUND10_OUT']!)
        ..createSync(recursive: true);
      final rows = <Object>[];
      for (final family in ['generated', 'dense']) {
        final r = SettlementRegion.decode(
          File('$expanded/$family-max.json').readAsStringSync(),
        )..journeyVersion = 1;
        r.setSpeed(0);
        final w = r.active.colony.world,
            art = FrontierLifeArt.world(w, r.localFinds),
            count = art.values.where(DistrictArt.sprites.contains).length;
        expect([w.width, w.height], [120, 110]);
        expect(count, greaterThan(0));
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
        final point = art.entries
            .firstWhere((e) => DistrictArt.sprites.contains(e.value))
            .key;
        final finds = r.localFinds.toList()
          ..sort((a, b) => a.id.compareTo(b.id));
        final nearest = finds.toList()
          ..sort(
            (a, b) =>
                ((a.focusCell.x - point.x).abs() +
                        (a.focusCell.y - point.y).abs())
                    .compareTo(
                      (b.focusCell.x - point.x).abs() +
                          (b.focusCell.y - point.y).abs(),
                    ),
          );
        final focus = nearest.first,
            village = focus.localVillage != null,
            group = finds
                .where((f) => (f.localVillage != null) == village)
                .toList();
        final name = 'district-$family';
        File('${out.path}/$name.json').writeAsStringSync(r.encode());
        rows.add({
          'name': name,
          'width': w.width,
          'height': w.height,
          'population': r.active.colony.people.length,
          'districtPieces': count,
          'focusFindId': focus.id,
          'focusButton': village ? 'View village' : 'Show on map',
          'focusIndex': group.indexOf(focus),
          'journeyVersion': r.journeyVersion,
          'terrainModifiedForCoverage': false,
        });
      }
      File('${out.path}/district-max-metadata.json')
          .writeAsStringSync(jsonEncode(rows));
    });
  }
}
