// disposable, funded maps for the two player-mode browser checks.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/colony_test.dart' show ordinaryClimate, paint;

void main() {
  test('write craft workplaces, live shared interiors and all home layout fixtures', () {
    final out = Directory(
      Platform.environment['ROUND2_OUT'] ?? '/tmp/roag-round2-crafts',
    )..createSync(recursive: true);
    final result = <String, Object>{};
    for (final mode in PlayMode.values) {
      final r = WorldDraft(
            '202',
            EnvironmentPreset.plains,
            mode,
          ).createRegion(),
          c = ordinaryClimate(r.capital.colony);
      r.setSpeed(0);
      c.session.money = 1000000;
      for (var x = 0; x <= 12; x++) {
        final cell = Cell(x, 15), lot = c.world.at(cell);
        if (!lot.path) {
          if ([Terrain.forest, Terrain.marsh].contains(lot.terrain) ||
              lot.scenery == Scenery.oak) {
            paint(c, Tool.clear, cell);
          }
          paint(c, Tool.path, cell);
        }
      }
      paint(c, Tool.cottage, const Cell(2, 14), const Cell(9, 14));
      result['build-${mode.label}'] = r.encode();
      for (final (tool, cell) in [
        (Tool.weaver, const Cell(2, 16)),
        (Tool.carpenter, const Cell(5, 16)),
        (Tool.inn, const Cell(8, 16)),
        (Tool.garden, const Cell(10, 16)),
      ]) {
        paint(c, tool, cell);
      }
      final inn = InteriorTarget.at(c, const Cell(8, 16))!;
      r.setSpeed(1);
      for (var i = 0; i < 1700; i++) {
        r.update(.05);
        if (c.workers(c.world.at(const Cell(2, 16)).placeId!) > 0 &&
            c.workers(c.world.at(const Cell(5, 16)).placeId!) > 0 &&
            inn.attendees(c).any((p) => p.activity == Activity.socialising) &&
            r.capital.produced[TradeGood.wares]! > 0) {
          break;
        }
      }
      r.setSpeed(0);
      expect(
        inn.attendees(c).any((p) => p.activity == Activity.socialising),
        isTrue,
      );
      expect(r.capital.produced[TradeGood.wares], greaterThan(0));
      result['lively-${mode.label}'] = r.encode();
      result['home-layouts-${mode.label}'] = [
        for (var variant = 0; variant < 3; variant++)
          c.world.cottages.entries
              .firstWhere(
                (e) =>
                    InteriorPlan.forTarget(
                      InteriorTarget(InteriorKind.house, e.key),
                      c,
                    ).variant ==
                    variant,
              )
              .key,
      ];
      final cave = WorldDraft(
            '202',
            EnvironmentPreset.caverns,
            mode,
          ).createRegion(),
          cavern = ordinaryClimate(cave.capital.colony);
      cavern.session.money = 1000000;
      cave.discoveries.add(Discovery.mineralWorks);
      var rockPlot = cavern.world.cells
          .where(
            (cell) => cavern.session.preview(Tool.mineralWorks, cell).valid,
          )
          .firstOrNull;
      if (rockPlot == null) {
        // authored cavern fixture: put rock beside an otherwise legal starting plot.
        cavern.session.world = cavern.world.replace(
          const Cell(2, 17),
          const Lot(terrain: Terrain.rock),
        );
        cavern.reconcile(cavern.session.world);
        rockPlot = const Cell(2, 16);
      }
      paint(cavern, Tool.mineralWorks, rockPlot);
      paint(cavern, Tool.cottage, const Cell(2, 14));
      cave.setSpeed(1);
      final works = InteriorTarget.at(cavern, rockPlot)!;
      for (var i = 0; i < 800 && works.attendees(cavern).isEmpty; i++) {
        cave.update(.05);
      }
      cave.setSpeed(0);
      expect(works.attendees(cavern), isNotEmpty);
      result['mineral-${mode.label}'] = {
        'save': cave.encode(),
        'cell': [rockPlot.x, rockPlot.y],
      };
    }
    File('${out.path}/fixtures.json').writeAsStringSync(jsonEncode(result));
  });
}
