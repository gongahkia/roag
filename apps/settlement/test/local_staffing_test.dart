import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show advance, ordinaryClimate, paint, village;
import 'local_village_test.dart' show advanceRegion;
import 'settlement_continuity_test.dart' show plan;

SettlementRegion busyHamlet() {
  final r =
      const WorldDraft(
          '202',
          EnvironmentPreset.plains,
          PlayMode.survival,
          true,
        ).createRegion(
          paidTechnology: true,
          ecologicalTerrain: true,
          livingTowns: true,
        )
        ..enableConnectedCharters()
        ..setSpeed(1);
  final c = r.active.colony;
  expect(plan(c, Tool.cottage, const Cell(2, 14), const Cell(5, 14)), isTrue);
  expect(plan(c, Tool.garden, const Cell(2, 16), const Cell(3, 16)), isTrue);
  until(
    r,
    () =>
        c.construction.orders.isEmpty &&
        c.people.values.every((p) => p.workId != null),
  );
  expect(plan(c, Tool.market, const Cell(5, 16)), isTrue);
  until(r, () => c.construction.orders.isEmpty);
  return r;
}

void until(SettlementRegion region, bool Function() done) {
  for (var step = 0; step < 3600 && !done(); step++) {
    region.update(.05);
  }
  expect(done(), isTrue);
}

void main() {
  test('placing a Market opens it without moving a named worker or paying for the walk', () {
    final r = busyHamlet(), c = r.active.colony;
    final market = c.places(Place.market).single.key;
    expect(c.jobs(market), 0);
    final old = {for (final p in c.people.values) p.homeId: p.workId!};
    final checkpoint = r.encode();
    final loaded = SettlementRegion.decode(checkpoint);
    expect(loaded.encode(), checkpoint);
    for (var i = 0; i < 1800 && c.jobs(market) == 0; i++) {
      final before = {
        for (final p in c.people.values)
          p.homeId: (p.cell, p.earned, p.workProgress, p.workedSeconds),
      };
      r.update(.05);
      loaded.update(.05);
      for (final p in c.people.values.where((p) => p.workId == market)) {
        expect((
          p.cell,
          p.earned,
          p.workProgress,
          p.workedSeconds,
        ), before[p.homeId]);
        expect(p.workProgress, 0, reason: 'finish the old shift first');
        expect(c.jobs(old[p.homeId]!), 1);
      }
    }
    expect(c.jobs(market), 1);
    final person = c.people.values.singleWhere((p) => p.workId == market);
    expect(person.activity, Activity.workTravel);
    expect(c.workers(market), 0);
    expect(c.staffed(market), isFalse);
    expect(r.active.stage, DevelopmentStage.hamlet);
    expect(loaded.active.colony.people[person.homeId]!.workId, market);
    final saved = r.encode(compactTerrain: true);
    final copy = SettlementRegion.decode(saved);
    final after = copy.active.colony;
    final vendor = after.people[person.homeId]!;
    expect(vendor.workId, market);
    expect(vendor.activity, Activity.workTravel);
    until(copy, () => vendor.activity == Activity.working);
    expect(vendor.cell, after.placeAccess(market));
    expect(vendor.earned, person.earned);
    expect(after.staffed(market), isTrue);
    until(copy, () => copy.active.stage == DevelopmentStage.village);
    expect(copy.pendingDiscovery, isNotNull);
    expect(copy.issueLandOffer(), isTrue);
    expect(copy.hasLandOffer, isTrue);
    final paid = vendor.earned;
    until(copy, () => vendor.earned > paid);
    expect(after.jobs(market), 1);
    for (final farm in after.places(Place.garden)) {
      expect(after.jobs(farm.key), greaterThanOrEqualTo(1));
    }
  });

  test(
    'restoring a broken connection lets the Market open without another order',
    () {
      final r = busyHamlet(), c = r.active.colony;
      final market = c.places(Place.market).single.key;
      paint(c, Tool.remove, const Cell(5, 15));
      for (var i = 0; i < 1000; i++) {
        r.update(.05);
      }
      expect(c.jobs(market), 0);
      expect(
        c.people.values.map((p) => c.kind(p.workId)),
        everyElement(Place.garden),
      );
      final copy = SettlementRegion.decode(r.encode());
      paint(copy.active.colony, Tool.path, const Cell(5, 15));
      until(copy, () => copy.active.stage == DevelopmentStage.village);
    },
  );

  test('cutting the road during a shift change keeps the keeper unpaid until reopening', () {
    final r = busyHamlet(), c = r.active.colony;
    final market = c.places(Place.market).single.key;
    until(r, () => c.jobs(market) > 0);
    final keeper = c.people.values.singleWhere((p) => p.workId == market);
    expect(keeper.activity, Activity.workTravel);
    final earned = keeper.earned;
    const approach = Cell(5, 15);
    paint(c, Tool.remove, approach);
    final cut = SettlementRegion.decode(r.encode());
    for (var i = 0; i < 580; i++) {
      cut.update(.05);
    }
    final stopped = cut.active.colony;
    expect(stopped.workers(market), 0);
    expect(stopped.people[keeper.homeId]!.earned, earned);
    expect(cut.active.stage, DevelopmentStage.hamlet);
    expect(plan(stopped, Tool.path, approach), isTrue);
    final repaired = SettlementRegion.decode(cut.encode(compactTerrain: true));
    until(repaired, () => repaired.active.stage == DevelopmentStage.village);
    expect(repaired.active.colony.jobs(market), 1);
    expect(repaired.active.colony.workers(market), 1);
  });

  test(
    'a new Workshop gets a spare hand while sole workers keep their jobs',
    () {
      final c = village(green: false);
      paint(c, Tool.garden, const Cell(9, 14));
      advance(c, 23);
      final farms = c.places(Place.garden).map((p) => p.key).toList();
      expect(farms.map(c.jobs), everyElement(2));
      paint(c, Tool.workshop, const Cell(10, 14), const Cell(12, 14));
      advance(c, 58);
      expect(farms.map(c.jobs), everyElement(1));
      final workshops = c.places(Place.workshop).map((p) => p.key).toList();
      expect(workshops.map(c.jobs).toList()..sort(), [0, 1, 1]);
      final settled = {for (final p in c.people.values) p.homeId: p.workId};
      advance(c, 185);
      expect({for (final p in c.people.values) p.homeId: p.workId}, settled);
      paint(c, Tool.cottage, const Cell(6, 14));
      advance(c, 190);
      expect(workshops.map(c.jobs), everyElement(1));
    },
  );

  test('an unemployed neighbour gets first chance at the next vacancy', () {
    final c = village(green: false);
    advance(c, 22);
    final farm = c.places(Place.garden).single.key;
    final current = c.people.values.where((p) => p.workId == farm).toList();
    expect(current, hasLength(2));
    paint(c, Tool.market, const Cell(11, 14));
    advance(c, 40);
    expect(current.map((p) => p.workId), everyElement(farm));
    expect(c.jobs(c.places(Place.market).single.key), 1);
  });

  test(
    'an idle resident in a separate village does not block a local shift',
    () {
      final r = WorldDraft(
        '202',
        EnvironmentPreset.plains,
        PlayMode.creative,
      ).createRegion();
      final c = ordinaryClimate(r.active.colony);
      paint(c, Tool.cottage, const Cell(2, 14), const Cell(3, 14));
      paint(c, Tool.garden, const Cell(2, 16));
      advanceRegion(r, 22);
      final farm = c.workplaces.single.key;
      expect(c.jobs(farm), 2);

      expect(r.unlockParcel(EnvironmentPreset.plains), isTrue);
      final village = r.frontier
          .singleWhere((v) => v.localVillage != null)
          .localVillage!;
      final workshop = c
          .places(Place.workshop)
          .firstWhere((p) => village.contains(p.value));
      paint(c, Tool.remove, workshop.value);
      advanceRegion(r, 24);
      expect(
        village.homes.any(
          (id) => c.people[id]!.workId == null && c.people[id]!.arrived,
        ),
        isTrue,
      );
      expect(c.world.pathRoute(village.root, c.world.arrival), isNull);
      expect(c.jobs(farm), 2);

      const site = Cell(5, 16);
      paint(c, Tool.market, site);
      final market = c.world.at(site).placeId!;
      final copy = SettlementRegion.decode(r.encode(compactTerrain: true));
      advanceRegion(copy, 180);
      final town = copy.active.colony;
      expect(town.jobs(market), 1);
      expect(town.jobs(farm), 1);
      expect(
        village.homes.every((id) => town.people[id]!.workId != market),
        isTrue,
      );
      expect(town.session.condition(market).productive, greaterThan(0));
    },
  );

  Colony pair([Tool workplace = Tool.garden]) {
    final c = ordinaryClimate(Colony(LandscapeSession(Landscape.create())));
    paint(c, Tool.cottage, const Cell(2, 14), const Cell(3, 14));
    paint(c, workplace, const Cell(2, 16));
    advance(c, 22);
    expect(c.jobs(c.workplaces.single.key), 2);
    return c;
  }

  test('a vacancy cannot interrupt an active shift or take its pay', () {
    final c = ordinaryClimate(Colony(LandscapeSession(Landscape.create())));
    paint(c, Tool.cottage, const Cell(2, 14), const Cell(3, 14));
    paint(c, Tool.garden, const Cell(2, 16));
    advance(c, 7);
    final farm = c.places(Place.garden).single.key;
    expect(c.workers(farm), 2);
    paint(c, Tool.market, const Cell(5, 16));
    final market = c.places(Place.market).single.key;
    final earned = c.workEarned;
    advance(c, 5);
    expect(c.workEarned, greaterThan(earned));
    expect(c.workers(farm), 2);
    expect(c.jobs(market), 0);
    advance(c, 10);
    final vendor = c.people.values.singleWhere((p) => p.workId == market);
    expect(vendor.lastWork, greaterThan(12));
    expect(c.jobs(farm), 1);
    expect(c.workers(market), 1);
  });

  test('the first Market takes precedence over a nearer second workplace', () {
    final c = pair();
    paint(c, Tool.workshop, const Cell(3, 16));
    paint(c, Tool.market, const Cell(6, 16));
    advance(c, 5);
    expect(c.jobs(c.places(Place.market).single.key), 1);
    expect(c.jobs(c.places(Place.workshop).single.key), 0);
    expect(c.jobs(c.places(Place.garden).single.key), 1);
  });

  test('a building site, emergency or severed home leaves no spare hand', () {
    final c = pair();
    expect(c.hasSpareStaff, isTrue);
    final person = c.people.values.first;
    person.safetyRole = 'evacuating';
    expect(c.hasSpareStaff, isFalse);
    person.safetyRole = null;
    paint(c, Tool.remove, const Cell(3, 15));
    expect(c.hasSpareStaff, isFalse);
    paint(c, Tool.path, const Cell(3, 15));
    expect(c.hasSpareStaff, isTrue);
    expect(plan(c, Tool.green, const Cell(5, 16)), isTrue);
    advance(c, .5);
    expect(c.construction.worker, isNotNull);
    expect(c.hasSpareStaff, isFalse);
    paint(c, Tool.market, const Cell(4, 16));
    advance(c, .5);
    expect(c.jobs(c.places(Place.market).single.key), 0);
    expect(c.construction.cancelAt(const Cell(5, 16)), isTrue);
    advance(c, 8);
    expect(c.jobs(c.places(Place.market).single.key), 1);
  });

  test('a borrowed crew returns before anyone takes a local vacancy', () {
    final c = pair();
    expect(c.workforce.accept(WorkforceAssignment.roadCrew, 'site-01'), isTrue);
    paint(c, Tool.market, const Cell(4, 16));
    advance(c, 15);
    expect(c.workforce.present, 2);
    expect(c.hasSpareStaff, isFalse);
    final market = c.places(Place.market).single.key;
    expect(c.jobs(market), 0);
    advance(c, 70);
    expect(c.workforce.agreement, isNull);
    expect(c.jobs(market), 1);
    expect(c.jobs(c.places(Place.garden).single.key), 1);
  });

  test('a second firefighter keeps watch even with an empty Market', () {
    final c = pair(Tool.firehouse);
    paint(c, Tool.market, const Cell(4, 16));
    advance(c, 185);
    expect(c.hasSpareStaff, isFalse);
    expect(c.jobs(c.places(Place.firehouse).single.key), 2);
    expect(c.jobs(c.places(Place.market).single.key), 0);
  });

  test('a kitchen cannot recruit from a working Farm until supplied', () {
    final c = pair();
    var supplied = false;
    c.industryAvailable = (_, _) => supplied;
    paint(c, Tool.communityKitchen, const Cell(4, 16));
    final kitchen = c.places(Place.communityKitchen).single.key;
    advance(c, 9);
    expect(c.jobs(kitchen), 0);
    supplied = true;
    advance(c, 8);
    expect(c.workers(kitchen), 1);
    expect(c.jobs(c.places(Place.garden).single.key), 1);
  });
}
