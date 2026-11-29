// disposable generated-world stress case built through normal construction.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/colony_test.dart' show ordinaryClimate, paint;
import '../test/local_village_test.dart' show advanceRegion;

void main() {
  test('export a generated Sunlands world with 96 individually simulated inhabitants', () {
    final out = Directory(Platform.environment['ROUND8_PERF_OUT']!)
      ..createSync(recursive: true);
    final r = WorldDraft(
          '202',
          EnvironmentPreset.sunlands,
          PlayMode.creative,
        ).createRegion()..setSpeed(0),
        c = ordinaryClimate(r.active.colony);
    void build(Tool t, Cell cell) {
      paint(c, t, cell);
      r.takeVillageControl(edited: [cell]);
    }

    for (var pass = 0; pass < 30; pass++) {
      var count = 0;
      for (final cell in c.world.cells.toList()) {
        final lot = c.world.at(cell);
        if (lot.buildingId != null ||
            lot.path ||
            cell.x % 4 != 1 && cell.y % 4 != 3) {
          continue;
        }
        if (lot.terrain == Terrain.forest && c.world.access(cell) != null) {
          build(Tool.clear, cell);
        }
        if (c.session.preview(Tool.path, cell).valid) {
          build(Tool.path, cell);
          count++;
        }
      }
      if (count == 0) break;
    }
    for (final cell in c.world.cells.toList()) {
      if (c.people.length >= 96) break;
      if (c.session.preview(Tool.cottage, cell).valid) {
        build(Tool.cottage, cell);
      }
    }
    expect(c.people, hasLength(96));
    var shops = 0;
    for (final cell in c.world.cells.toList()) {
      if (shops >= 80) break;
      if (c.session.preview(Tool.workshop, cell).valid) {
        build(Tool.workshop, cell);
        shops++;
      }
    }
    expect(shops, greaterThanOrEqualTo(50));
    advanceRegion(r, 170);
    r.setSpeed(0);
    expect(c.people, hasLength(96));
    expect(c.people.values.every((p) => p.arrived), isTrue);
    expect(c.workEarned, greaterThan(0));
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    final name = 'sunlands-96-Creative';
    File('${out.path}/$name-initial.json').writeAsStringSync(r.encode());
    final casesFile = File('${out.path}/cases.json');
    final cases = jsonDecode(casesFile.readAsStringSync()) as Map;
    cases[name] = {
      'mode': 'Creative',
      'towns': [
        {
          'site': r.activeId,
          'residents': 96,
          'arrived': 96,
          'weather': 'clear',
          'season': c.season.name,
          'size': [c.world.width, c.world.height],
        },
      ],
      'villages': 1,
      'exploredFinds': 0,
      'parcels': 0,
      'knownSites': r.discovered.length,
      'shipments': [],
      'home': [2, 14],
      'drag': [
        [2, 13],
        [3, 13],
        [4, 13],
      ],
      'workplaces': shops,
      'workedCoins': c.workEarned / 1000,
    };
    casesFile.writeAsStringSync(jsonEncode(cases));
  });
}
