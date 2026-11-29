import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/boundary_art.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_creation.dart';

import 'habitat_fixture.dart';
import 'colony_test.dart' show paint;

SettlementRegion gateTown(PlayMode mode) {
  final r = habitatTown(mode, populated: false), c = r.active.colony;
  paint(c, Tool.path, const Cell(6, 13), const Cell(6, 14));
  paint(c, Tool.wideFrontierGate, const Cell(5, 13));
  paint(c, Tool.cottage, const Cell(8, 11));
  return r;
}

void main() {
  test('all 28 native boundary pieces load; seeded panels and gate states cover their sources', () {
    final frames = jsonDecode(
      File('assets/manifest.json').readAsStringSync(),
    )['frames'];
    expect(BoundaryArt.sprites, hasLength(28));
    for (final sprite in BoundaryArt.sprites) {
      expect(frames[sprite]['rect'].skip(2), [12, 12]);
    }
    final r = gateTown(PlayMode.creative), c = r.active.colony;
    final seen = <String>{};
    for (final t in [
      Tool.boundaryPanel,
      Tool.stockade,
      Tool.barFence,
      Tool.boundaryTower,
      Tool.frontierGate,
    ]) {
      for (var x = 2; x < 24; x++) {
        if (t == Tool.frontierGate) {
          paint(c, Tool.path, Cell(x + 1, 16));
        }
        paint(c, t, Cell(x, 16));
        seen.add(BoundaryArt.frame(c.world, Cell(x, 16)));
        paint(c, Tool.remove, Cell(x, 16));
        if (t == Tool.frontierGate) {
          paint(c, Tool.remove, Cell(x + 1, 16));
        }
      }
    }
    expect(seen.length, greaterThanOrEqualTo(21));
  });
  test('Undo restores a removed closed gate open when a traveller has committed to its approach', () {
    final r = gateTown(PlayMode.creative),
        c = r.active.colony,
        root = const Cell(5, 13),
        id = c.world.at(root).placeId!;
    expect(c.toggleGate(id), isTrue);
    paint(c, Tool.remove, root);
    final person = c.people.values.first;
    person
      ..arrived = true
      ..cell = const Cell(6, 14)
      ..x = 6.5
      ..y = 14.5
      ..activity = Activity.returning
      ..destination = person.homeId;
    person.route.addAll([
      const Cell(6, 13),
      const Cell(6, 12),
      const Cell(7, 12),
      const Cell(8, 12),
    ]);
    expect(c.session.undo(), isTrue);
    c.reconcile(c.session.world);
    expect(c.gates[id]!.closed, isFalse);
    expect(c.world.roadCell(const Cell(6, 13)), isTrue);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} paid boundary chains, native wide approaches, closures and history survive reload',
      () {
        final r = gateTown(mode),
            c = r.active.colony,
            root = const Cell(5, 13),
            id = c.world.at(root).placeId!;
        final money = c.session.money;
        for (var y = 16; y < 21; y++) {
          paint(c, Tool.stockade, Cell(4, y));
        }
        expect(
          c.session.money,
          money - (mode == PlayMode.creative ? 0 : 5 * Rules.cost('stockade')),
        );
        expect(
          c.session.preview(Tool.wideFrontierGate, const Cell(10, 14)).valid,
          isFalse,
        );
        expect(c.gateIssue(id), isNull);
        expect(c.toggleGate(id), isTrue);
        expect(c.world.roadCell(const Cell(6, 13)), isFalse);
        expect(c.world.access(const Cell(8, 11)), isNotNull);
        expect(BoundaryArt.frame(c.world, root), BoundaryArt.crop(1, 6));
        final copy = SettlementRegion.decode(r.encode());
        expect(copy.encode(), r.encode());
        expect(copy.active.colony.world.closures, c.world.closures);
        final hazard = const Cell(9, 15);
        c.applyRoadClosures(c.world, {hazard});
        expect(c.world.closures, {hazard, const Cell(6, 13)});
        expect(c.toggleGate(id), isTrue);
        expect(c.world.roadCell(const Cell(6, 13)), isTrue);
        expect(c.gates[id]!.closed, isFalse);
        expect(c.session.undo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.session.redo(), isTrue);
        c.reconcile(c.session.world);
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
      },
    );
    test(
      '${mode.label} gates retain a return road and wait for committed travellers',
      () {
        final r = gateTown(mode),
            c = r.active.colony,
            id = c.world.at(const Cell(5, 13)).placeId!;
        final person = c.people.values.first;
        person.route.add(const Cell(6, 13));
        expect(c.gateIssue(id), contains('travellers'));
        expect(c.toggleGate(id), isFalse);
        person.route.clear();
        for (var y = 12; y < 15; y++) {
          paint(c, Tool.remove, Cell(1, y));
        }
        expect(c.gateIssue(id), contains('alternate'));
        expect(c.toggleGate(id), isFalse);
        paint(c, Tool.path, const Cell(1, 14), const Cell(1, 12));
        expect(c.gateIssue(id), isNull);
        expect(c.toggleGate(id), isTrue);
        paint(c, Tool.remove, const Cell(5, 13));
        expect(c.world.closures, isEmpty);
        expect(c.session.undo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.world.closures, contains(const Cell(6, 13)));
        expect(c.toggleGate(id), isTrue);
        expect(c.world.closures, isEmpty);
      },
    );
  }
}
