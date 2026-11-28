import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';

void main() {
  test('sixteen accepted civic details occupy separate native cells', () {
    final ledger = jsonDecode(
      File('../../docs/world-builder/sprite-selections/round-04-plan.json')
          .readAsStringSync(),
    );
    final frames = jsonDecode(
      File('assets/manifest.json').readAsStringSync(),
    )['frames'];
    final rows = (ledger['sprites'] as List)
        .where((r) => r['tranche'] == 'Communal rooms and civic art')
        .toList();
    expect(rows, hasLength(16));
    for (final r in rows) {
      expect(frames[r['binding']]['id'], r['id']);
      expect(frames[r['binding']]['rect'], r['rect']);
      expect(r['rect'].skip(2), [12, 12]);
      expect(InteriorPlan.sprites, contains(r['binding']));
    }
    for (final place in [
      Place.pyramidalHall,
      Place.domedPavilion,
      Place.fortifiedGate,
      Place.stoneRetreat,
    ]) {
      final plan = InteriorPlan(InteriorKind.building, place: place),
          cells = <Cell>{};
      expect(plan.objects, hasLength(8));
      for (final o in plan.objects) {
        expect(cells.add(o.cell), isTrue);
        expect(plan.edge(o.cell), isFalse);
        expect(plan.contains(o.cell), isTrue);
        expect(InteriorPlan.actorCells, isNot(contains(o.cell)));
      }
    }
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} civic and home projections preserve exact state and continuation',
      () {
        final r = habitatTown(mode, populated: false), c = r.capital.colony;
        paint(c, Tool.cottage, const Cell(2, 14), const Cell(7, 14));
        final tools = [
          Tool.pyramidalHall,
          Tool.domedPavilion,
          Tool.fortifiedGate,
          Tool.stoneRetreat,
        ];
        for (var i = 0; i < tools.length; i++) {
          paint(c, tools[i], Cell(2 + i * 3, 16));
        }
        final before = r.encode(),
            control = SettlementRegion.decode(r.encode());
        void project() {
          for (final cell in [
            const Cell(2, 14),
            for (var i = 0; i < 4; i++) Cell(2 + i * 3, 16),
          ]) {
            final target = InteriorTarget.at(c, cell)!,
                plan = InteriorPlan.forTarget(target, c);
            plan.actors(target, c);
          }
        }

        project();
        expect(r.encode(), before);
        r.setSpeed(1);
        control.setSpeed(1);
        for (var i = 0; i < 300; i++) {
          project();
          r.update(.05);
          control.update(.05);
        }
        expect(r.encode(), control.encode());
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
      },
    );
  }
}
