import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/reasons.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'local_village_test.dart' show advanceRegion;
import 'round2_habitats_test.dart' show until;

const counter = Cell(4, 16);
const access = Cell(4, 15);
const supplies = TradeGood.provisions;

SettlementRegion street(
  Tool service, {
  int stock = 12,
  Tool? park,
  bool pair = false,
}) {
  final r = habitatTown(PlayMode.survival, populated: false);
  final t = r.active, c = t.colony;
  paint(c, service, counter);
  if (pair) paint(c, Tool.apothecary, const Cell(5, 16));
  if (park != null) paint(c, park, const Cell(2, 13));
  paint(c, Tool.cottage, const Cell(2, 14), const Cell(7, 14));
  t.stock[supplies] = t.produced[supplies] = stock;
  return r;
}

void main() {
  for (final (service, park) in [
    (Tool.communityKitchen, Tool.green),
    (Tool.bakehouse, Tool.hall),
    (Tool.apothecary, Tool.green),
  ]) {
    test(
      'neighbours revisit a staffed ${service.label} after the ${park.label} opens first',
      () {
        final r = street(service, park: park), t = r.active, c = t.colony;
        final id = c.world.at(counter).placeId!;
        final leisure = c.world.at(const Cell(2, 13)).placeId!;
        final actual = c.onServiceVisit!;
        final guests = <String>{};
        c.onServiceVisit = (site, p) {
          if (site == id) {
            expect(c.workers(id), 1);
            expect(p.cell, c.placeAccess(site));
            expect(
              p.socialProgress,
              greaterThanOrEqualTo(Rules.socialDuration),
            );
            expect(p.workId, isNot(site));
            guests.add(p.homeId);
          }
          actual(site, p);
        };
        advanceRegion(r, Rules.day);
        final b = t.industry.batches[id]!;
        expect(c.session.condition(leisure).uses, greaterThan(0));
        expect(guests.length, greaterThanOrEqualTo(2));
        expect(b.served, greaterThanOrEqualTo(guests.length));
        expect(b.completed, b.served + b.portions);
        expect(t.stock[supplies]! + b.consumed, t.produced[supplies]);
      },
    );
  }
  test('food and care can overlap but neither refreshes an active benefit', () {
    final r = street(Tool.communityKitchen, pair: true, stock: 24);
    final t = r.active, c = t.colony;
    final actual = c.onServiceVisit!;
    final visits = <String, double>{};
    bool overlap = false;
    c.onServiceVisit = (id, p) {
      final b = t.industry.batches[id], served = b?.served;
      final care = p.careBenefitUntil, food = p.mealBenefitUntil;
      actual(id, p);
      if (b == null || served == b.served) return;
      final key = '${p.homeId}/${b.kind}';
      final last = visits[key];
      if (last != null) {
        expect(
          c.clock - last,
          greaterThanOrEqualTo(Rules.serviceBenefitDuration),
        );
      }
      expect(b.kind.healthService ? care : food, lessThanOrEqualTo(c.clock));
      visits[key] = c.clock;
      overlap |= p.careBenefitUntil > c.clock && p.mealBenefitUntil > c.clock;
    };
    advanceRegion(r, Rules.day * 3);
    expect(overlap, isTrue);
    expect(t.industry.batches.values.every((b) => b.served > 0), isTrue);
    expect(
      c.people.values.map((p) => p.leisureIssue),
      isNot(contains(Reason.marketUnstaffed)),
    );
  });
  test(
    'a cook leaving mid-visit neither spends a serving nor grants a meal',
    () {
      final r = street(Tool.foodStall, stock: 1), t = r.active, c = t.colony;
      final id = c.world.at(counter).placeId!;
      until(
        r,
        () => c.people.values.any(
          (p) =>
              p.destination == id &&
              p.activity == Activity.socialising &&
              p.socialProgress >= 2,
        ),
      );
      final guest = c.people.values.singleWhere(
        (p) => p.destination == id && p.activity == Activity.socialising,
      );
      final cook = c.people.values.singleWhere((p) => p.workId == id);
      paint(c, Tool.remove, c.world.cottages[cook.homeId]!);
      advanceRegion(r, .05);
      expect(c.workers(id), 0);
      expect(guest.socialProgress, 0);
      expect(guest.leisureIssue, isNot(Reason.marketUnstaffed));
      final replacement = SettlementRegion.decode(r.encode());
      final b = replacement.active.industry.batches[id]!;
      expect(b.portions, 1);
      expect(b.served, 0);
      expect(guest.mealBenefitUntil, lessThan(c.clock));
      until(replacement, () => b.served == 1);
      expect(b.consumed, 1);
      expect(b.portions, 0);
    },
  );

  test(
    'one serving draws one guest and survives pause, reload and a broken route',
    () {
      final r = street(Tool.communityKitchen, stock: 1),
          t = r.active,
          c = t.colony;
      final id = c.world.at(counter).placeId!;
      bool visiting(Resident p) =>
          p.destination == id &&
          [
            Activity.socialising,
            Activity.socialTravel,
            Activity.socialWaiting,
          ].contains(p.activity);
      until(
        r,
        () => c.people.values.any((p) => visiting(p) && p.socialProgress >= 1),
      );
      final diner = c.people.values.where(visiting).single;
      final save = r.encode(compactTerrain: true);
      r.update(1);
      expect(r.encode(compactTerrain: true), save);
      final copy = SettlementRegion.decode(save),
          other = SettlementRegion.decode(save);
      final site = copy.active.industry.batches[id]!;
      final next = copy.active.colony;
      expect(site.served, 0);
      expect(site.portions, 1);
      expect(next.people[diner.homeId]!.cell, access);
      paint(next, Tool.remove, access);
      advanceRegion(copy, 20);
      expect(site.served, 0);
      expect(site.portions, 1);
      expect(next.people.values.every((p) => p.mealBenefitUntil < 0), isTrue);
      paint(next, Tool.path, access);
      until(copy, () => site.served == 1);
      expect(site.consumed, 1);
      expect(site.portions, 0);
      advanceRegion(r, 30);
      advanceRegion(other, 30);
      expect(other.encode(), r.encode());
      expect(t.industry.batches[id]!.served, 1);
      expect(diner.mealBenefitUntil, greaterThan(c.clock));
      expect(
        c.people.values.where((p) => p.mealBenefitUntil > c.clock),
        hasLength(1),
      );
    },
  );
}
