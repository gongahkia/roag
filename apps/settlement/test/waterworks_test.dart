import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';
import 'package:roag_settlement/water_art.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'local_village_test.dart' show advanceRegion;

SettlementRegion waterTown(PlayMode mode) {
  final r = habitatTown(mode, populated: false), c = r.capital.colony;
  var w = c.world.replace(const Cell(2, 10), const Lot(terrain: Terrain.water));
  for (var x = 1; x < 6; x++) {
    w = w.replace(
      Cell(x, 17),
      const Lot(terrain: Terrain.forest, scenery: Scenery.oak),
    );
  }
  c.session.world = w;
  c.reconcile(w);
  for (final (tool, p) in [
    (Tool.cistern, const Cell(2, 11)),
    (Tool.cultivatedBed, const Cell(4, 13)),
    (Tool.garden, const Cell(5, 13)),
    (Tool.washPlace, const Cell(6, 13)),
    (Tool.lumberCamp, const Cell(2, 16)),
    (Tool.weaver, const Cell(10, 16)),
  ]) {
    paint(c, tool, p);
  }
  paint(c, Tool.trough, const Cell(3, 11), const Cell(7, 11));
  paint(c, Tool.cottage, const Cell(2, 14), const Cell(9, 14));
  return r;
}

void main() {
  test(
    'thirty waterworks frames; trough construction rejects bends and junctions',
    () {
      expect(WaterArt.sprites.length, 30);
      final r = waterTown(PlayMode.creative), c = r.capital.colony;
      var w = c.world.replace(const Cell(4, 10), const Lot(path: true));
      c.session.world = w;
      c.reconcile(w);
      expect(evaluate(w, Tool.trough, const Cell(3, 10)).valid, isFalse);
      expect(evaluate(w, Tool.cistern, const Cell(9, 13)).valid, isFalse);
      expect(WaterArt.trough(w, const Cell(4, 11)), WaterArt.crop(32, 4));
    },
  );
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} actual maintenance and attended washing conserve supplies and replay',
      () {
        final r = waterTown(mode),
            t = r.capital,
            c = t.colony,
            source = c.world.at(const Cell(2, 11)).placeId!,
            wash = c.world.at(const Cell(6, 13)).placeId!;
        expect(t.water.budget(t, wash), 0);
        r.setSpeed(1);
        for (
          var tick = 0;
          tick < 8000 && (t.industry.batches[wash]?.served ?? 0) == 0;
          tick++
        ) {
          r.update(.05);
        }
        expect(t.industry.batches[wash]?.served, greaterThan(0));
        final b = t.industry.batches[source]!, s = t.industry.batches[wash]!;
        expect(b.consumed, greaterThan(0));
        expect(b.completed, b.served + b.portions);
        expect(s.completed, s.served + s.portions);
        expect(t.water.credits[source], inInclusiveRange(0, 20));
        expect(
          t.stock[TradeGood.materials]! + b.consumed,
          t.produced[TradeGood.materials],
        );
        expect(
          t.stock[TradeGood.wares]! + s.consumed,
          t.produced[TradeGood.wares],
        );
        final saved = r.encode(), copy = SettlementRegion.decode(saved);
        expect(copy.encode(), saved);
        advanceRegion(r, 20);
        advanceRegion(copy, 20);
        expect(copy.encode(), r.encode());
        paint(c, Tool.remove, const Cell(1, 15));
        final before = jsonEncode(t.industry.toJson()),
            credit = jsonEncode(t.water.toJson()),
            earned = c.workEarned;
        advanceRegion(r, 10);
        expect(jsonEncode(t.industry.toJson()), before);
        expect(jsonEncode(t.water.toJson()), credit);
        expect(c.workEarned, earned);
        expect(c.session.undo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.session.redo(), isTrue);
        c.reconcile(c.session.world);
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
        final malformed = jsonDecode(r.encode());
        malformed['towns'][0]['water']['credits'][source] = 21;
        expect(
          () => SettlementRegion.decode(jsonEncode(malformed)),
          throwsFormatException,
        );
      },
    );
  }
}
