import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';

import 'colony_test.dart' show advance, ordinaryClimate, paint;
import 'goal11_trade_test.dart' show commerceFixture, runUntil;

bool queue(Colony town, Tool tool, Cell cell, [Cell? end]) {
  town.construction.begin(tool, cell);
  if (end != null) town.session.stroke!.paintTo(end);
  return town.construction.queueStroke();
}

void main() {
  test('the founding crew lays the road before work behind it can begin', () {
    final town = ordinaryClimate(
      Colony(LandscapeSession(Landscape.create(202))),
    );
    const end = Cell(10, 15), home = Cell(10, 14);
    expect(queue(town, Tool.cottage, home), isFalse);
    expect(queue(town, Tool.path, const Cell(7, 15), end), isTrue);
    expect(queue(town, Tool.cottage, home), isTrue);
    expect(town.world.at(end).path, isFalse);
    expect(town.world.at(home).cottage, isNull);
    advance(town, 1);
    expect(town.construction.charterWorker, isNotNull);
    expect(
      town.construction.charterWorker!.activity,
      Activity.constructionTravel,
    );
    final save = town.encode(), restored = Colony.decode(save);
    expect(restored.encode(), save);
    advance(town, 30);
    advance(restored, 30);
    expect(town.world.at(end).path, isTrue);
    expect(town.world.at(home).cottage, isNotNull);
    expect(town.construction.orders, isEmpty);
    expect(restored.encode(), town.encode());
  });

  test(
    'a resident diverts from an assigned job and unused coins can be returned',
    () {
      final town = ordinaryClimate(
        Colony(LandscapeSession(Landscape.create(202))),
      );
      paint(town, Tool.cottage, const Cell(2, 14));
      paint(town, Tool.garden, const Cell(4, 14));
      advance(town, 15);
      final person = town.people.values.single, job = person.workId;
      expect(job, isNotNull);
      const planned = Cell(5, 14);
      final money = town.session.money;
      expect(queue(town, Tool.workshop, planned), isTrue);
      expect(town.construction.cancelAt(planned), isTrue);
      expect(town.session.money, money);
      expect(queue(town, Tool.workshop, planned), isTrue);
      for (var i = 0; i < 600 && town.construction.worker != person; i++) {
        advance(town, .05);
      }
      expect(town.construction.worker, same(person));
      expect(person.workId, job);
      expect(town.workers(job!), 0);
      final save = town.encode();
      final restored = Colony.decode(save);
      expect(restored.encode(), save);
      advance(town, 12);
      advance(restored, 12);
      expect(town.world.at(planned).place, Place.workshop);
      expect(restored.encode(), town.encode());
    },
  );

  test(
    'woodland must have road access and cleared timber enters trade stock',
    () {
      const accessible = Cell(4, 14), remote = Cell(4, 9);
      const tree = Lot(terrain: Terrain.forest, scenery: Scenery.oak);
      final world = Landscape.create(202)
          .replace(accessible, tree)
          .replace(remote, tree);
      final town = ordinaryClimate(Colony(LandscapeSession(world)));
      final region = SettlementRegion.fromColony(town);
      final start = region.active.stock[TradeGood.materials]!;
      expect(queue(town, Tool.clear, remote), isFalse);
      expect(queue(town, Tool.clear, accessible), isTrue);
      expect(town.world.at(accessible).scenery, Scenery.oak);
      advance(town, 16);
      expect(town.world.at(accessible).scenery, Scenery.none);
      expect(region.active.stock[TradeGood.materials], start + 2);
      expect(region.active.produced[TradeGood.materials], 2);
    },
  );

  test('repairs restore a damaged home only after a mender works on it', () {
    final town = ordinaryClimate(
      Colony(LandscapeSession(Landscape.create(202))),
    );
    const site = Cell(2, 14);
    paint(town, Tool.cottage, site);
    final condition = town.session.condition(town.world.at(site).buildingId!);
    condition.health = 50;
    final money = town.session.money;
    final cost = condition.repairCost;
    expect(queue(town, Tool.repair, site), isTrue);
    expect(town.session.money, money - cost);
    expect(condition.health, 50);
    advance(town, 12);
    expect(condition.health, 100);
    expect(condition.repairs, 1);
    expect(town.construction.orders, isEmpty);
  });

  test('movers visit the source and keep the home identity on completion', () {
    final town = ordinaryClimate(
      Colony(LandscapeSession(Landscape.create(202))),
    );
    const source = Cell(6, 14), destination = Cell(2, 14);
    paint(town, Tool.cottage, source);
    final identity = town.world.at(source).buildingId!;
    expect(town.construction.queueMove(source, destination), isTrue);
    final order = town.construction.orders.single;
    expect(order.collected, isFalse);
    for (var i = 0; i < 300 && !order.collected; i++) {
      advance(town, .05);
    }
    expect(order.collected, isTrue);
    expect(town.construction.worker!.cell, const Cell(6, 15));
    expect(town.world.at(source).buildingId, identity);
    final restored = Colony.decode(town.encode());
    advance(restored, 20);
    expect(restored.world.at(source).cottage, isNull);
    expect(restored.world.at(destination).buildingId, identity);
  });

  test('a smoke-heavy workshop needs spacing from nearby homes', () {
    final town = ordinaryClimate(
      Colony(LandscapeSession(Landscape.create(202))),
    );
    town.session.unlimited = true;
    paint(town, Tool.cottage, const Cell(2, 14));
    expect(queue(town, Tool.forge, const Cell(4, 14)), isFalse);
    expect(town.session.historyError, contains('nearest home'));
    expect(queue(town, Tool.forge, const Cell(5, 14)), isTrue);
  });

  test(
    'regional workers walk out, help the receiver and return after reload',
    () {
      final region = commerceFixture();
      final sender = region.capital;
      final receiver = region.towns['site-01']!;
      paint(receiver.colony, Tool.garden, const Cell(4, 16));
      final office = sender.colony.workforce;
      runUntil(
        region,
        () =>
            region.workforceOffer(sender) != null &&
            office.volunteers().take(2).length == 2,
      );
      final initial = receiver.colony.productionBonus!(Place.garden);
      final offer = region.workforceOffer(sender)!;
      expect(offer.assignment, WorkforceAssignment.harvestCrew);
      expect(
        region.acceptWorkforce(sender, receiver.siteId, offer.assignment),
        isTrue,
      );
      expect(region.workforceOffer(sender), isNull);
      expect(office.present, lessThan(2));
      final travelling = SettlementRegion.decode(region.encode());
      final travellingOffice = travelling.capital.colony.workforce;
      runUntil(travelling, () => travellingOffice.present == 2, limit: 40);
      final away = SettlementRegion.decode(travelling.encode());
      final awayOffice = away.capital.colony.workforce;
      final ids = awayOffice.agreement!.members;
      expect(
        away.towns[receiver.siteId]!.colony.productionBonus!(Place.garden),
        closeTo(initial + .30, 1e-9),
      );
      for (final id in ids) {
        expect(away.capital.colony.people[id]!.visible, isFalse);
      }
      runUntil(away, () => awayOffice.agreement == null, limit: 60);
      expect(
        away.towns[receiver.siteId]!.colony.productionBonus!(Place.garden),
        initial,
      );
      for (final id in ids) {
        expect(
          away.capital.colony.people[id]!.activity,
          isNot(Activity.awayOnDuty),
        );
      }
    },
  );
}
