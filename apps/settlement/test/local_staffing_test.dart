import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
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
  test(
    'a spare farm worker can take the first Market job without a free shift',
    () {
      final r = busyHamlet(), c = r.active.colony;
      final market = c.places(Place.market).single.key;
      expect(c.jobs(market), 0);
      final before = r.encode();
      final offer = c.transferTo(market)!;
      expect(r.encode(), before);
      final resident = c.people[offer.homeId]!;
      final cell = resident.cell, paid = c.workEarned, earned = resident.earned;
      expect(c.transferWorker(offer), isTrue);
      expect(resident.cell, cell);
      expect(c.jobs(offer.from), 1);
      expect(c.jobs(market), 1);
      expect(c.workers(market), 0);
      expect(c.workEarned, paid);
      expect(resident.earned, earned);
      expect(c.transferTo(market), isNull);
      expect(c.transferWorker(offer), isFalse);
      expect(r.active.stage, DevelopmentStage.hamlet);
      until(r, () => resident.activity == Activity.workTravel);
      final saved = r.encode(compactTerrain: true);
      final copy = SettlementRegion.decode(saved);
      expect(copy.active.colony.people[offer.homeId]!.workId, market);
      until(copy, () => copy.active.stage == DevelopmentStage.village);
      final vendor = copy.active.colony.people[offer.homeId]!;
      expect(vendor.cell, copy.active.colony.placeAccess(market));
      expect(copy.active.colony.staffed(market), isTrue);
      expect(copy.pendingDiscovery, isNotNull);
      expect(copy.issueLandOffer(), isTrue);
      expect(copy.hasLandOffer, isTrue);
    },
  );
  test(
    'a severed road invalidates the offer without changing the old assignment',
    () {
      final r = busyHamlet(), c = r.active.colony;
      final market = c.places(Place.market).single.key;
      final offer = c.transferTo(market)!;
      paint(c, Tool.remove, const Cell(5, 15));
      final broken = r.encode();
      expect(c.transferTo(market), isNull);
      expect(c.transferWorker(offer), isFalse);
      expect(r.encode(), broken);
      expect(SettlementRegion.decode(broken).encode(), broken);
      paint(c, Tool.path, const Cell(5, 15));
      until(r, () => c.transferTo(market) != null);
      expect(c.transferWorker(c.transferTo(market)!), isTrue);
      until(r, () => r.active.stage == DevelopmentStage.village);
    },
  );
  test(
    'the last local worker, emergency crews and builders keep their jobs',
    () {
      final r = busyHamlet(), c = r.active.colony;
      final market = c.places(Place.market).single.key;
      final offer = c.transferTo(market)!;
      final worker = c.people[offer.homeId]!;
      final other = c.people.values.singleWhere(
        (p) => p.workId == offer.from && p != worker,
      );
      other.safetyRole = 'evacuating';
      expect(c.transferWorker(offer), isFalse);
      other.safetyRole = null;
      worker.safetyRole = 'evacuating';
      expect(c.transferWorker(offer), isFalse);
      worker.safetyRole = null;
      expect(plan(c, Tool.green, const Cell(4, 16)), isTrue);
      until(r, () => c.construction.worker != null);
      final builder = c.construction.worker!;
      expect(
        c.transferWorker((
          homeId: builder.homeId,
          from: builder.workId!,
          to: market,
        )),
        isFalse,
      );
      expect(c.transferTo(market)?.homeId, isNot(builder.homeId));
      expect(c.jobs(market), 0);
      expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    },
  );
}
