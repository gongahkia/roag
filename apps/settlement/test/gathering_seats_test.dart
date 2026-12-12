import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'local_village_test.dart' show advanceRegion;

const spot = Cell(2, 13), garden = Cell(9, 16);

SettlementRegion gatheringStreet(
  Tool venue, {
  bool fallback = false,
  bool damage = false,
}) {
  final region = habitatTown(PlayMode.survival, populated: false);
  final c = region.active.colony;
  paint(c, Tool.garden, const Cell(3, 16));
  paint(c, venue, spot);
  if (fallback) paint(c, Tool.festivalGarden, garden);
  if (damage) c.session.condition(c.world.at(spot).placeId!).health = 70;
  paint(c, Tool.cottage, const Cell(2, 14), const Cell(7, 14));
  c.eventRng = 1;
  advanceRegion(region, 89);
  expect(c.event, isNull);
  expect(
    c.people.values.where((p) => p.lastSocial >= 0).length,
    greaterThanOrEqualTo(2),
  );
  expect(
    c.people.values.where((p) => p.lastWork >= 0).length,
    greaterThanOrEqualTo(2),
  );
  return region;
}

void main() {
  test('a two-seat venue cannot swallow the Festival Garden gathering', () {
    final r = gatheringStreet(Tool.shadeGrove, fallback: true),
        c = r.active.colony;
    expect(c.capacity(c.world.at(spot).placeId), 2);
    advanceRegion(r, 10);
    final e = c.event!;
    expect(e.green, c.world.at(garden).placeId);
    expect(e.awarded.length, greaterThanOrEqualTo(Rules.gatheringStart));
    final copy = SettlementRegion.decode(r.encode());
    advanceRegion(r, 20);
    advanceRegion(copy, 20);
    expect(copy.encode(), r.encode());
  });
  test('no meeting space leaves the next evening and event roll available', () {
    final r = gatheringStreet(Tool.shadeGrove), c = r.active.colony;
    final roll = c.eventRng;
    advanceRegion(r, 30);
    expect(c.event, isNull);
    expect(c.eventRng, roll);
    expect(c.cooldownDay, 0);
    paint(c, Tool.green, garden);
    advanceRegion(r, 130);
    expect(c.event!.awarded.length, greaterThanOrEqualTo(Rules.gatheringStart));
  });
  test('a seated guest keeps a place at the Reading Room', () {
    final r = gatheringStreet(Tool.readingRoom), c = r.active.colony;
    final id = c.world.at(spot).placeId!;
    final visitor = Visit(
      'visit-1',
      VisitorRole.librarian,
      id,
      c.clock,
      c.placeAccess(id)!,
    );
    visitor.actor
      ..activity = Activity.socialising
      ..destination = id;
    c.visits[visitor.id] = visitor;
    advanceRegion(r, 1.1);
    expect(visitor.hosting, isTrue);
    expect(c.event!.invited, hasLength(3));
  });
  test('a crew walking to another town does not take two invitations', () {
    final r = gatheringStreet(Tool.green), c = r.active.colony;
    expect(
      c.workforce.accept(WorkforceAssignment.harvestCrew, 'site-01'),
      isTrue,
    );
    final away = c.workforce.agreement!.members;
    advanceRegion(r, 10);
    expect(c.workforce.present, 2);
    expect(c.event!.invited, hasLength(4));
    expect(c.event!.invited.where(away.contains), isEmpty);
    expect(c.event!.awarded.length, greaterThanOrEqualTo(Rules.gatheringStart));
  });
  for (final (tool, damaged, limit) in [
    (Tool.wellCourt, false, 4),
    (Tool.green, true, 3),
  ]) {
    test(
      '${tool.label} invites at most $limit neighbours for $limit seats',
      () {
        final r = gatheringStreet(tool, damage: damaged), c = r.active.colony;
        final id = c.world.at(spot).placeId!;
        expect(c.capacity(id), limit);
        advanceRegion(r, 10);
        final e = c.event!;
        expect(e.invited, hasLength(limit));
        expect(c.occupancy(id), lessThanOrEqualTo(limit));
        expect(e.awarded.length, greaterThanOrEqualTo(Rules.gatheringStart));
        expect(e.awarded.every(e.invited.contains), isTrue);
      },
    );
  }
}
