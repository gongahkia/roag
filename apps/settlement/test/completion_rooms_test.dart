import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show ordinaryClimate, paint;

void main() {
  final fixtures = <String, Object>{};
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} completed rooms preserve saves and matched continuation',
      () {
        final region = WorldDraft(
          '202',
          EnvironmentPreset.plains,
          mode,
        ).createRegion();
        final colony = ordinaryClimate(region.capital.colony);
        region.setSpeed(0);
        colony.session.money = 1000000;
        for (var x = 0; x <= 12; x++) {
          final cell = Cell(x, 15), lot = colony.world.at(cell);
          if (!lot.path) {
            if ([Terrain.forest, Terrain.marsh].contains(lot.terrain) ||
                lot.scenery == Scenery.oak) {
              paint(colony, Tool.clear, cell);
            }
            paint(colony, Tool.path, cell);
          }
        }
        paint(colony, Tool.cottage, const Cell(2, 14), const Cell(9, 14));
        for (final (tool, cell) in [
          (Tool.readingRoom, const Cell(2, 16)),
          (Tool.musicHall, const Cell(5, 16)),
          (Tool.market, const Cell(8, 16)),
          (Tool.inn, const Cell(11, 16)),
        ]) {
          paint(colony, tool, cell);
        }
        final before = region.encode(),
            control = SettlementRegion.decode(region.encode());
        final sprites = <String>{};
        for (final x in [2, 5, 8, 11]) {
          final target = InteriorTarget.at(colony, Cell(x, 16))!;
          final plan = InteriorPlan.forTarget(target, colony), cells = <Cell>{};
          expect(
            plan.objects.length,
            x == 11
                ? 23
                : x == 8
                ? 15
                : x == 2
                ? 13
                : 7,
          );
          for (final object in plan.objects) {
            expect(plan.contains(object.cell), isTrue);
            expect(plan.edge(object.cell), isFalse);
            expect(cells.add(object.cell), isTrue);
            expect(InteriorPlan.actorCells.contains(object.cell), isFalse);
            sprites.add(object.sprite);
          }
          expect(target.attendees(colony), isEmpty);
        }
        expect(sprites, containsAll(['inn-soup', 'inn-milk']));
        expect(region.encode(), before);
        fixtures[mode.label] = before;
        region.setSpeed(1);
        control.setSpeed(1);
        for (var i = 0; i < 300; i++) {
          for (final x in [2, 5, 8, 11]) {
            final target = InteriorTarget.at(colony, Cell(x, 16))!;
            InteriorPlan.forTarget(target, colony).actors(target, colony);
          }
          region.update(.05);
          control.update(.05);
        }
        expect(region.encode(), control.encode());
        expect(
          SettlementRegion.decode(region.encode()).encode(),
          region.encode(),
        );
      },
    );
  }
  tearDownAll(() {
    final out = Platform.environment['COMPLETION_ROOMS_OUT'];
    if (out != null) {
      Directory(out).createSync(recursive: true);
      File('$out/fixtures.json').writeAsStringSync(jsonEncode(fixtures));
    }
  });
}
