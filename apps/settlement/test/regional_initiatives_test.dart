import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'goal11_trade_test.dart' show commerceFixture, runUntil, minted, cash;
import 'waterworks_test.dart' show waterTown;
import 'working_coasts_test.dart' show buildCoast;

void main() {
  test('a sluice consumes one charge and protects only its low ground', () {
    final r = waterTown(PlayMode.creative), town = r.capital, c = town.colony;
    final id = c.places(Place.cistern).single.key;
    r.setSpeed(1);
    runUntil(
      r,
      () => town.water.ready(town, id) && town.industry.portions(id) > 0,
    );
    final batch = town.industry.batches[id]!, count = batch.portions;
    expect(r.setSluice(town, id), true);
    expect(c.storedWaterNear!(const Cell(2, 12)), true);
    expect(r.setSluice(town, id, releaseTo: town), true);
    expect(batch.portions, count - 1);
    expect(batch.completed, batch.portions + batch.served);
    expect(c.storedWaterNear!(const Cell(2, 12)), false);
    expect(c.floodDamageMultiplier!(const Cell(2, 12)), .7);
    expect(c.floodDamageMultiplier!(const Cell(2, 9)), 1);
    expect(r.setSluice(town, id, releaseTo: town), false);
    final saved = r.encode();
    final copy = SettlementRegion.decode(saved);
    expect(copy.encode(), saved);
    expect(copy.capital.colony.floodDamageMultiplier!(const Cell(2, 12)), .7);
    final invalid = jsonDecode(saved);
    invalid['initiatives'][town.siteId][4] = 7;
    expect(
      () => SettlementRegion.decode(jsonEncode(invalid)),
      throwsFormatException,
    );
  });

  test(
    'the seasonal fair reserves goods and pays through completed visits',
    () {
      final r = commerceFixture(connect: false), town = r.capital;
      runUntil(
        r,
        () => r.canBookFair(town) && town.stock[TradeGood.provisions]! >= 3,
      );
      final cashBefore = cash(r), mintedBefore = minted(r);
      final stock = town.stock[TradeGood.provisions]!;
      expect(r.bookFair(town, FairMerchant.grocer), true);
      expect(r.bookFair(town, FairMerchant.grocer), false);
      expect(town.stock[TradeGood.provisions], stock - 3);
      expect(cash(r), cashBefore);
      final saved = r.encode(), copy = SettlementRegion.decode(r.encode());
      expect(copy.encode(), saved);
      runUntil(r, () => r.initiatives(town.siteId)!.fairSales > 0);
      runUntil(copy, () => copy.initiatives(town.siteId)!.fairSales > 0);
      expect(copy.encode(), r.encode());
      expect(r.initiatives(town.siteId)!.fairStock, 2);
      expect(cash(r) - cashBefore, minted(r) - mintedBefore);
    },
  );

  test('local productive work collects remedies and prepares a guild heir', () {
    final r = waterTown(PlayMode.creative), town = r.capital, c = town.colony;
    paint(c, Tool.foragingCamp, const Cell(4, 16));
    final grove = c.places(Place.foragingCamp).single.key;
    final workshop = c.places(Place.weaver).single.key;
    expect(r.chooseGuildSeat(town, workshop), true);
    c.onProductiveWork!(grove, Place.foragingCamp, 12);
    expect(r.initiatives(town.siteId)!.leaf, 1);
    c.onProductiveWork!(workshop, Place.weaver, 60);
    expect(r.guildSuccessionDue(town), false);
    c.clock += 301;
    expect(r.guildSuccessionDue(town), true);
    expect(r.keepGuildHeir(town), true);
    expect(r.keepGuildHeir(town), false);
    expect(c.worksiteBonus!(workshop), .15);
    expect(c.worksiteBonus!('weaver-9999'), 0);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });

  test(
    'a rescue watch redirects a real outbound shipment without losing escrow',
    () {
      final r = const WorldDraft(
        '5',
        EnvironmentPreset.saltCoast,
        PlayMode.creative,
      ).createRegion();
      final home = r.capital, port = buildCoast(home.colony);
      expect(r.chartHarbour(home.siteId), true);
      expect(r.found(RegionalCommerce.offshoreSite), true);
      final target = r.towns[RegionalCommerce.offshoreSite]!;
      final dock = buildCoast(target.colony, fishing: false);
      expect(r.connectTrade(home.siteId, target.siteId), true);
      r.setSpeed(1);
      final wharf = home.colony.world.at(port.cargo).placeId!;
      runUntil(r, () => home.colony.workers(wharf) > 0);
      expect(r.stationPilots(home, wharf), true);
      runUntil(
        r,
        () => r.initiatives(home.siteId)!.seamanship == 36,
        limit: 500,
      );
      home.stock[TradeGood.materials] = 1;
      home.produced[TradeGood.materials] = 1;
      expect(r.armPilotWatch(home), true);
      bool outbound(RegionalShipment s) =>
          s.state == ShipmentState.transit &&
          s.origin == home.siteId &&
          s.progress > 1;
      runUntil(r, () => r.shipments.values.any(outbound));
      final vessel = r.shipments.values.firstWhere(outbound);
      paint(target.colony, Tool.remove, dock.access);
      runUntil(r, () => vessel.blockedSince >= 0);
      expect(r.divertFreight(home, vessel), true);
      expect(vessel.returning, true);
      final save = r.encode(), copy = SettlementRegion.decode(r.encode());
      expect(copy.encode(), save);
      runUntil(r, () => vessel.terminal);
      runUntil(copy, () => copy.shipments[vessel.id]!.terminal);
      expect(vessel.state, ShipmentState.returned);
      expect(r.encode(), copy.encode());
      expect(home.exportsEarned, 0);
      expect(target.importsSpent, 0);
    },
  );
}
