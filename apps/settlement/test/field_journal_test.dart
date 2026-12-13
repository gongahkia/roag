import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/field_journal.dart';
import 'package:roag_settlement/caravan_presentation.dart';
import 'package:roag_settlement/world_creation.dart';

import 'goal11_trade_test.dart' show commerceFixture, cash, minted;
import 'colony_test.dart' show paint;

SettlementRegion scholarshipTown(PlayMode mode) {
  final r = commerceFixture(), c = r.capital.colony;
  final at = c.world.cells.firstWhere(
    (p) => evaluate(c.world, Tool.archive, p).valid,
  );
  paint(c, Tool.archive, at);
  r.setFreeBuild(mode == PlayMode.creative);
  r.capital.journal.enabled = true;
  r.setSpeed(0);
  return r;
}

void main() {
  test('twenty-three native travel crops; only real first directions queue reports', () {
    expect(JourneyArt.sprites, hasLength(23));
    final j = FieldJournal();
    final a = FieldReport(
      'shipment-1',
      'site-00',
      'site-01',
      'wares',
      1,
      1,
      50,
      ['road-01'],
    );
    j.record(a);
    expect(j.reports, isEmpty);
    j.enabled = true;
    j.record(a);
    j.record(
      FieldReport('shipment-2', 'site-00', 'site-01', 'materials', 2, 2, 51, [
        'road-01',
      ]),
    );
    expect(j.reports, hasLength(1));
    expect(j.budget(false), 0);
    var used = 0;
    j.work(4, () => used++);
    j.work(8, () => used++);
    expect(used, 1);
    expect(j.pending, isNull);
    j.record(a);
    expect(j.pending, isNull);
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} actual freight, native caravans and Archive work preserve ledgers and continue in background',
      () {
        final r = scholarshipTown(mode), t = r.capital;
        final base = cash(r), mint = minted(r);
        r.setSpeed(1);
        var saw = false;
        for (
          var i = 0;
          i < 14000 && !t.journal.reports.values.any((p) => p.complete);
          i++
        ) {
          r.update(.05);
          for (final town in r.towns.values) {
            for (final p in caravanPoses(town.colony, r)) {
              final s = r.shipments[p.shipment]!,
                  actor = town.colony.actor(p.actor)!;
              expect(s.collected, isTrue);
              expect(s.terminal, isFalse);
              expect(s.maritime, isFalse);
              expect(p.bounds.width, closeTo(12, 1e-9));
              expect(p.position.dx, actor.x * 12 + 6);
              saw = true;
            }
          }
          if (i == 100) r.visit('site-01');
        }
        expect(saw, isTrue);
        expect(t.journal.reports.values.any((p) => p.complete), isTrue);
        expect(r.activeId, 'site-01');
        expect(cash(r) - base, minted(r) - mint);
        for (final p in t.journal.reports.values) {
          final s = r.shipments[p.shipment]!;
          expect(s.state, ShipmentState.delivered);
          expect(p.delivered, s.finished);
          expect(p.quantity, s.quantity);
        }
        final saved = r.encode(), copy = SettlementRegion.decode(saved);
        expect(copy.encode(), saved);
        for (var i = 0; i < 800; i++) {
          r.update(.05);
          copy.update(.05);
        }
        expect(copy.encode(), r.encode());
        final bad = jsonDecode(saved);
        bad['towns'][0]['journal']['reports'][0]['progress'] = 13;
        expect(
          () => SettlementRegion.decode(jsonEncode(bad)),
          throwsFormatException,
        );
      },
    );
  }
}
