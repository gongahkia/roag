import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/build_art.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/work_appearance.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'local_village_test.dart' show advanceRegion;
import 'round2_habitats_test.dart' show until;

const craftStalls = [Tool.potteryStall, Tool.leatherStall, Tool.toolStall];
void main() {
  test('all nine selected sources are used by native stalls, fittings and the blade pose', () {
    final plan = jsonDecode(
      File('../../docs/world-builder/sprite-selections/round-03-plan.json')
          .readAsStringSync(),
    );
    final rows = (plan['sprites'] as List)
        .where((r) => r['slice'] == 'craft-stalls')
        .toList();
    final frames = jsonDecode(
      File('assets/manifest.json').readAsStringSync(),
    )['frames'];
    expect(rows, hasLength(9));
    for (final row in rows) {
      final frame = frames[row['binding']];
      expect(frame['id'], row['id']);
      expect(frame['rect'], row['rect']);
      expect(frame['rect'].skip(2), [12, 12]);
      expect(
        InteriorPlan.sprites.contains(row['binding']) ||
            BuildArt.workSprites.contains(row['binding']) ||
            row['binding'] == 'work-blade-cream',
        isTrue,
      );
    }
    for (final tool in craftStalls) {
      final place = tool.place!;
      expect(place.workCapacity, 1);
      expect(place.visitorCapacity, 2);
      expect(place.income, 350);
      expect(place.craftsWares, isTrue);
      expect(place.coveredLeisure, isTrue);
      final plan = InteriorPlan(InteriorKind.building, place: place),
          cells = <Cell>{};
      for (final object in plan.objects) {
        expect(plan.contains(object.cell), isTrue);
        expect(plan.edge(object.cell), isFalse);
        expect(cells.add(object.cell), isTrue);
        expect(InteriorPlan.actorCells.contains(object.cell), isFalse);
      }
    }
    expect(
      WorkAppearance.poses[WorkAppearance.workplaces[Place.leatherStall]!],
      'work-blade',
    );
  });
  for (final mode in PlayMode.values) {
    for (final tool in craftStalls) {
      test(
        '${mode.label} ${tool.label} requires actual work and preserves production, history and exact continuation',
        () {
          final r = habitatTown(mode, populated: false),
              c = r.capital.colony,
              money = c.session.money;
          paint(c, tool, const Cell(2, 16));
          final id = c.world.at(const Cell(2, 16)).placeId!;
          expect(
            c.session.money,
            money - (mode == PlayMode.survival ? 18000 : 0),
          );
          expect(c.staffed(id), isFalse);
          advanceRegion(r, 5);
          expect(c.workEarned, 0);
          expect(r.capital.produced[TradeGood.wares], 0);
          paint(c, Tool.cottage, const Cell(2, 14), const Cell(5, 14));
          until(
            r,
            () => c.workers(id) > 0 && r.capital.produced[TradeGood.wares]! > 0,
          );
          expect(c.session.conditions[id]!.productive, greaterThan(0));
          expect(c.staffed(id), isTrue);
          expect(c.workEarned, greaterThan(0));
          final target = InteriorTarget.at(c, const Cell(2, 16))!;
          expect(target.attendees(c), isNotEmpty);
          final copy = SettlementRegion.decode(r.encode());
          expect(copy.encode(), r.encode());
          r.setSpeed(1);
          copy.setSpeed(1);
          for (var i = 0; i < 200; i++) {
            r.update(.05);
            copy.update(.05);
          }
          expect(copy.encode(), r.encode());
          r.setSpeed(0);
          final earned = c.workEarned,
              produced = r.capital.produced[TradeGood.wares],
              clock = c.clock,
              treasury = c.session.money;
          expect(
            c.session.relocate(
              evaluateMove(c.world, const Cell(2, 16), const Cell(6, 16)),
            ),
            isTrue,
          );
          c.reconcile(c.session.world);
          expect(c.world.at(const Cell(6, 16)).placeId, id);
          expect(target.location(c), const Cell(6, 16));
          expect(c.session.undo(), isTrue);
          c.reconcile(c.session.world);
          expect(target.location(c), const Cell(2, 16));
          expect(c.session.redo(), isTrue);
          c.reconcile(c.session.world);
          expect(target.location(c), const Cell(6, 16));
          expect(c.workEarned, earned);
          expect(r.capital.produced[TradeGood.wares], produced);
          expect(c.clock, clock);
          expect(c.session.money, treasury);
          expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
          paint(c, Tool.remove, const Cell(1, 15));
          final stopped = c.workEarned,
              stock = r.capital.produced[TradeGood.wares];
          advanceRegion(r, 10);
          expect(c.workers(id), 0);
          expect(c.staffed(id), isFalse);
          expect(c.workEarned, stopped);
          expect(r.capital.produced[TradeGood.wares], stock);
          expect(target.attendees(c), isEmpty);
        },
      );
    }
  }
}
