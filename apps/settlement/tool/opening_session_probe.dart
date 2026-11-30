import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/world_creation.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/local_development.dart';
import 'package:roag_settlement/model.dart';

import 'goal08_fixture.dart' show add;

void main() {
  test('paid opening route measures real work, Village, discovery and first parcel', () {
    final out = Directory(Platform.environment['OPENING_PROBE_OUT']!)
      ..createSync(recursive: true);
    final rows = <Object>[];
    for (final mode in PlayMode.values) {
      for (final seed in ['1', '5', '202', 'birch']) {
        for (final preset in [
          EnvironmentPreset.plains,
          EnvironmentPreset.woodlands,
        ]) {
          final r = WorldDraft(seed, preset, mode, true).createRegion(
                guidedConstruction:
                    Platform.environment['OPENING_GUIDED'] == 'true',
              ),
              c = r.capital.colony;
          final name = '$seed-${preset.name}-${mode.name}';
          r.setSpeed(0);
          File('${out.path}/$name-initial.json').writeAsStringSync(r.encode());
          final money = c.session.money;
          for (var x = 7; x <= 10; x++) {
            add(c, Tool.path, Cell(x, 15));
          }
          for (var x = 2; x <= 5; x++) {
            add(c, Tool.cottage, Cell(x, 14));
          }
          add(c, Tool.market, const Cell(4, 16));
          add(c, Tool.garden, const Cell(6, 14));
          add(c, Tool.workshop, const Cell(8, 14));
          add(c, Tool.green, const Cell(6, 16));
          final buildCost = money - c.session.money;
          r.setSpeed(1);
          double? firstWork, village, discovery, parcel;
          for (var tick = 0; tick < 12000; tick++) {
            r.update(.05);
            if (firstWork == null && c.workEarned > 0) firstWork = r.clock;
            if (village == null &&
                r.capital.stage.index >= DevelopmentStage.village.index) {
              village = r.clock;
            }
            if (r.pendingDiscovery != null) {
              discovery ??= r.clock;
              final offer = r.pendingDiscovery!;
              expect(
                r.chooseDiscovery(offer.milestone, offer.choices.first.id),
                isTrue,
              );
            }
            if (r.expansionIssue(EnvironmentPreset.woodlands) == null) {
              final before = c.session.money,
                  cost = r.freeBuild ? 0 : r.parcelPrice;
              expect(r.unlockParcel(EnvironmentPreset.woodlands), isTrue);
              expect(c.session.money, before - cost);
              parcel = r.clock;
              break;
            }
          }
          expect(parcel, isNotNull, reason: name);
          final saved = r.encode();
          expect(SettlementRegion.decode(saved).encode(), saved);
          File('${out.path}/$name-parcel.json').writeAsStringSync(saved);
          rows.add({
            'case': name,
            'mode': mode.name,
            'buildCost': buildCost,
            'firstWorkSeconds': firstWork,
            'villageSeconds': village,
            'discoverySeconds': discovery,
            'parcelSeconds': parcel,
            'money': c.session.money,
            'workEarned': c.workEarned,
            'developmentTiles': LocalDevelopment.of(r.capital).tiles,
          });
        }
      }
    }
    File('${out.path}/results.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(rows));
  }, timeout: const Timeout(Duration(minutes: 8)));
}
