import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/build_art.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'round2_habitats_test.dart' show until;
import 'local_village_test.dart' show advanceRegion;

const civicLandmarks = [
  Tool.pyramidalHall,
  Tool.domedPavilion,
  Tool.terracedShrine,
  Tool.fortifiedGate,
  Tool.stoneRetreat,
];
void main() {
  test('five accepted civic exteriors are loaded and rooms keep native separate cells', () {
    final plan = jsonDecode(
      File('../../docs/world-builder/sprite-selections/round-03-plan.json')
          .readAsStringSync(),
    );
    final selected = (plan['sprites'] as List)
        .where((s) => s['slice'] == 'civic-landmarks')
        .toList();
    final frames = jsonDecode(
      File('assets/manifest.json').readAsStringSync(),
    )['frames'];
    expect(selected, hasLength(5));
    for (final row in selected) {
      expect(frames[row['binding']]['id'], row['id']);
      expect(frames[row['binding']]['rect'], row['rect']);
      expect(row['rect'].skip(2), [12, 12]);
      expect(BuildArt.civicSprites, contains(row['binding']));
    }
    for (final tool in civicLandmarks) {
      final place = tool.place!,
          room = InteriorPlan(InteriorKind.building, place: place),
          cells = <Cell>{};
      expect(place.civicVenue, isTrue);
      expect(place.income, 0);
      expect(place.workCapacity, 0);
      expect(
        place.visitorCapacity,
        lessThanOrEqualTo(InteriorPlan.actorCells.length),
      );
      expect(room.objects, isNotEmpty);
      for (final o in room.objects) {
        expect(room.contains(o.cell), isTrue);
        expect(room.edge(o.cell), isFalse);
        expect(cells.add(o.cell), isTrue);
        expect(InteriorPlan.actorCells.contains(o.cell), isFalse);
      }
    }
  });
  for (final mode in PlayMode.values) {
    for (final tool in civicLandmarks) {
      test(
        '${mode.label} ${tool.label} earns civic fellowship through visits and preserves history',
        () {
          final r = habitatTown(mode, populated: false),
              c = r.capital.colony,
              money = c.session.money;
          paint(c, tool, const Cell(2, 16));
          final id = c.world.at(const Cell(2, 16)).placeId!;
          expect(
            c.session.money,
            money - (mode == PlayMode.survival ? Rules.cost(tool.name) : 0),
          );
          final target = InteriorTarget.at(c, const Cell(2, 16))!;
          expect(target.attendees(c), isEmpty);
          expect(c.session.conditions[id]?.uses ?? 0, 0);
          paint(c, Tool.cottage, const Cell(2, 14), const Cell(5, 14));
          final identity = {
            for (final p in c.people.values)
              p.homeId: (p.name, p.bodyId, p.palette),
          };
          until(
            r,
            () =>
                (c.session.conditions[id]?.uses ?? 0) > 0 &&
                c.people.values.any((p) => p.heritageBenefitUntil > c.clock),
          );
          expect(
            c.people.values
                .where((p) => p.heritageBenefitUntil > c.clock)
                .every((p) => p.heritageStrength == 3),
            isTrue,
          );
          expect(c.workEarned, 0);
          expect(r.capital.produced[TradeGood.wares], 0);
          expect(r.capital.produced[TradeGood.provisions], 0);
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
          final uses = c.session.conditions[id]!.uses,
              clock = c.clock,
              treasury = c.session.money;
          expect(
            c.session.relocate(
              evaluateMove(c.world, const Cell(2, 16), const Cell(6, 16)),
            ),
            isTrue,
          );
          c.reconcile(c.session.world);
          expect(target.location(c), const Cell(6, 16));
          expect(c.session.undo(), isTrue);
          c.reconcile(c.session.world);
          expect(target.location(c), const Cell(2, 16));
          expect(c.session.redo(), isTrue);
          c.reconcile(c.session.world);
          expect(target.location(c), const Cell(6, 16));
          expect(c.session.conditions[id]!.uses, uses);
          expect(c.clock, clock);
          expect(c.session.money, treasury);
          expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
          for (final p in c.people.values) {
            expect((p.name, p.bodyId, p.palette), identity[p.homeId]);
          }
          paint(c, Tool.remove, const Cell(1, 15));
          final stopped = c.session.conditions[id]!.uses;
          advanceRegion(r, 10);
          expect(c.session.conditions[id]!.uses, stopped);
          expect(target.attendees(c), isEmpty);
        },
      );
    }
  }
}
