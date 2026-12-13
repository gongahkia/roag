import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'ferry_fixture.dart';
import 'gathering_seats_test.dart' show gatheringStreet, spot;
import 'habitat_fixture.dart';
import 'local_village_test.dart' show advanceRegion;
import 'round2_habitats_test.dart' show until;
import 'settlement_continuity_test.dart' show plan;

const venue = Cell(14, 16);

SettlementRegion street(Tool tool) {
  final r = habitatTown(PlayMode.survival, populated: false),
      c = r.active.colony;
  paint(c, Tool.cottage, const Cell(2, 14), const Cell(13, 14));
  paint(c, tool, venue);
  return r;
}

void replay(SettlementRegion r) {
  final copy = SettlementRegion.decode(r.encode(compactTerrain: true));
  expect(copy.encode(), r.encode());
  advanceRegion(r, 45);
  advanceRegion(copy, 45);
  expect(copy.encode(), r.encode());
}

// Older edits cleared the destination but left the journey labelled as a visit.
void checkOldVisit(SettlementRegion r, Resident person) {
  final data = jsonDecode(r.encode());
  final town = data['towns'][0]['colony']['colony'];
  final row = (town['residents'] as List).singleWhere(
    (p) => p['id'] == person.homeId,
  );
  row['activity'] = 'socialTravel';
  final checkpoint = SettlementRegion.decodeCheckpoint(jsonEncode(data));
  expect(checkpoint.recovered, isTrue);
  expect(checkpoint.region.encode(), r.encode());
  expect(SettlementRegion.decodeCheckpoint(r.encode()).recovered, isFalse);

  void rejects(void Function() edit) {
    edit();
    expect(
      () => SettlementRegion.decode(jsonEncode(data)),
      throwsFormatException,
    );
  }

  if (person.route.isEmpty) {
    rejects(() => town['planning'] = []);
  } else {
    rejects(() => row['replan'] = false);
    row['replan'] = true;
    rejects(
      () => row['route'] = [
        [31, 28],
      ],
    );
    row['route'] = [
      [person.route.first.x, person.route.first.y],
    ];
  }
  rejects(() => row['socialProgress'] = 1);
  row['socialProgress'] = 0;
  rejects(() => row['destination'] = 'market-999');
  rejects(() => row.remove('destination'));
}

void main() {
  test('finishing a Market removal turns shoppers around before autosave', () {
    final r = street(Tool.market), c = r.active.colony;
    final id = c.world.at(venue).placeId;
    until(
      r,
      () =>
          c.people.values.any((p) => p.destination == id && p.segmentSpeed > 0),
    );
    expect(plan(c, Tool.remove, venue), isTrue);
    until(r, () => c.construction.orders.isEmpty);
    expect(c.world.at(venue).placeId, isNull);
    expect(
      c.people.values.any((p) => p.activity == Activity.socialTravel),
      isFalse,
    );
    final shoppers = c.people.values
        .where(
          (p) =>
              p.activity == Activity.returning &&
              p.replanAfterEdge &&
              p.segmentSpeed > 0,
        )
        .toList();
    expect(shoppers, isNotEmpty);
    final visits = [for (final p in shoppers) p.lastShopping];
    replay(r);
    expect([for (final p in shoppers) p.lastShopping], visits);
  });

  test(
    'undoing a Hall keeps the current step and repairs interrupted visits',
    () {
      final r = street(Tool.hall), c = r.active.colony;
      bool visiting(Resident p) =>
          p.activity == Activity.socialTravel && p.segmentSpeed > 0;
      until(r, () => c.people.values.any(visiting));
      final p = c.people.values.firstWhere(visiting);
      final step = (p.x, p.y, p.route.first, p.segmentSpeed);
      expect(c.session.undo(), isTrue);
      c.reconcile(c.session.world, restored: true);
      expect(c.world.at(venue).placeId, isNull);
      expect((p.x, p.y, p.route.single, p.segmentSpeed), step);
      expect(p.activity, Activity.returning);
      expect(p.destination, isNull);
      expect(p.replanAfterEdge, isTrue);
      checkOldVisit(r, p);
      replay(r);
    },
  );

  test(
    'a passenger keeps their seat and can reload on either side of landing',
    () {
      final r = ferryTown(PlayMode.survival), c = r.active.colony;
      const green = Cell(15, 14);
      final id = c.world.at(green).placeId!;
      bool aboard(Resident p) => p.destination == id && p.ferryRide != null;
      until(r, () => c.people.values.any(aboard));
      final p = c.people.values.firstWhere(aboard);
      final ride = p.ferryRide;
      paint(c, Tool.remove, green);
      expect(p.ferryRide, ride);
      expect(p.activity, Activity.returning);
      expect(c.ferries.single.passengers, contains(p.homeId));
      checkOldVisit(r, p);
      final copy = SettlementRegion.decode(r.encode(compactTerrain: true));
      until(r, () => p.ferryRide == null);
      until(copy, () => copy.active.colony.people[p.homeId]!.ferryRide == null);
      expect(copy.encode(), r.encode());
      expect(c.planning.any((q) => q.id == p.homeId && q.plan), isTrue);
      checkOldVisit(r, p);
      replay(r);
      expect(p.lastSocial, lessThan(0));
    },
  );

  test('taking down the gathering venue ends invitations without awards', () {
    final r = gatheringStreet(Tool.green), c = r.active.colony;
    until(
      r,
      () => c.people.values.any(
        (p) => p.activity == Activity.gatheringTravel && p.segmentSpeed > 0,
      ),
    );
    final gathering = c.event!;
    final awards = gathering.awarded.toSet();
    paint(c, Tool.remove, spot);
    expect(gathering.state, 'ended');
    expect(
      c.people.values.any((p) => p.activity == Activity.gatheringTravel),
      isFalse,
    );
    replay(r);
    expect(gathering.awarded, awards);
  });
}
