import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'local_village_test.dart' show advanceRegion;
import 'round2_habitats_test.dart' show until;

SettlementRegion textileTown(PlayMode mode) {
  final r = habitatTown(mode, populated: false), c = r.capital.colony;
  var w = c.world;
  for (var x = 1; x < 6; x++) {
    w = w.replace(
      Cell(x, 17),
      const Lot(terrain: Terrain.forest, scenery: Scenery.oak),
    );
  }
  c.session.world = w;
  c.reconcile(w);
  paint(c, Tool.lumberCamp, const Cell(2, 16));
  paint(c, Tool.tailor, const Cell(5, 16));
  paint(c, Tool.wardrobe, const Cell(8, 16));
  paint(c, Tool.cottage, const Cell(2, 14), const Cell(9, 14));
  return r;
}

void main() {
  test('all 34 native textile crops occupy separate display cells, preserving actor space', () {
    final frames = jsonDecode(
      File('assets/manifest.json').readAsStringSync(),
    )['frames'];
    final seen = <String>{};
    for (final kind in [Place.tailor, Place.wardrobe]) {
      final plan = InteriorPlan(InteriorKind.building, place: kind),
          cells = <Cell>{};
      for (final o in plan.objects) {
        seen.add(o.sprite);
        expect(frames[o.sprite]['rect'].sublist(2), [12, 12]);
        expect(cells.add(o.cell), isTrue);
        expect(plan.edge(o.cell), isFalse);
        expect(InteriorPlan.actorCells, isNot(contains(o.cell)));
      }
    }
    expect(seen, hasLength(34));
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} actual timber, tailoring and arrived wardrobe service conserve inputs',
      () {
        final r = textileTown(mode), t = r.capital, c = t.colony;
        final tailor = c.world.at(const Cell(5, 16)).placeId!,
            wardrobe = c.world.at(const Cell(8, 16)).placeId!;
        until(
          r,
          () =>
              t.industry.batches[wardrobe]?.served != null &&
              t.industry.batches[wardrobe]!.served > 0,
        );
        final b = t.industry.batches[wardrobe]!,
            a = t.industry.batches[tailor]!;
        expect(b.served + b.portions, b.completed);
        expect(b.consumed - b.completed, inInclusiveRange(0, 1));
        expect(t.produced[TradeGood.wares], a.completed);
        expect(t.stock[TradeGood.wares]! + b.consumed, a.completed);
        expect(
          c.people.values.any((p) => p.careBenefitUntil > c.clock),
          isTrue,
        );
        expect(c.workEarned, greaterThan(0));
        final saved = r.encode(), copy = SettlementRegion.decode(saved);
        expect(copy.encode(), saved);
        for (var i = 0; i < 400; i++) {
          r.update(.05);
          copy.update(.05);
        }
        expect(copy.encode(), r.encode());
      },
    );
    test(
      '${mode.label} no Wares means no wardrobe service; road cuts freeze batches',
      () {
        final r = textileTown(mode), t = r.capital, c = t.colony;
        final wardrobe = c.world.at(const Cell(8, 16)).placeId!;
        expect(t.industry.budget(t, wardrobe, Place.wardrobe), 0);
        expect(c.staffed(wardrobe), isFalse);
        until(
          r,
          () =>
              t.industry.batches[wardrobe]?.served != null &&
              t.industry.batches[wardrobe]!.served > 0,
        );
        paint(c, Tool.remove, const Cell(1, 15));
        final before = jsonEncode(t.industry.toJson()), earned = c.workEarned;
        advanceRegion(r, 10);
        expect(jsonEncode(t.industry.toJson()), before);
        expect(c.workEarned, earned);
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
        expect(c.session.undo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.session.redo(), isTrue);
        c.reconcile(c.session.world);
        expect(jsonEncode(t.industry.toJson()), before);
      },
    );
  }
}
