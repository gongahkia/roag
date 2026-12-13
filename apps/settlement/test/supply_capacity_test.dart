import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';

import 'colony_test.dart' show paint;
import 'discovery_dialog_test.dart' show woodlandCache;
import 'goal11_trade_test.dart' show cash, commerceFixture, minted, runUntil;

const food = TradeGood.provisions, stall = Cell(6, 16);

(SettlementRegion, FrontierFind) fairTown() {
  final (r, find) = woodlandCache();
  r.setFreeBuild(true);
  final t = r.capital, c = t.colony;
  paint(c, Tool.market, stall);
  paint(c, Tool.cottage, const Cell(2, 14), const Cell(3, 14));
  r.setSpeed(1);
  runUntil(r, () => r.canBookFair(t));
  t.supplied[food] = 31;
  expect(r.bookFair(t, FairMerchant.grocer), isTrue);
  paint(c, Tool.remove, stall);
  expect(t.supplied[food], 28);
  return (r, find);
}

void main() {
  test('a cache leaves space for unsold imports when a fair closes', () {
    final (r, find) = fairTown();
    final t = r.capital;
    expect(r.frontierSupplyAmount(find), 1);
    expect(
      r.exploreFrontier(find, resolution: FrontierResolution.supplies),
      isTrue,
    );
    expect(t.supplied[food], 29);
    expect(
      r.exploreFrontier(find, resolution: FrontierResolution.supplies),
      isFalse,
    );
    final copy = SettlementRegion.decode(r.encode(compactTerrain: true));
    runUntil(
      copy,
      () => copy.initiatives(t.siteId)!.fairStock == 0,
      limit: 1000,
    );
    expect(copy.capital.supplied[food], 32);
    expect(SettlementRegion.decode(copy.encode()).encode(), copy.encode());
  });

  test('a full older fair holds its crates until the Market reopens', () {
    final (r, find) = fairTown();
    final t = r.capital;
    expect(
      r.exploreFrontier(find, resolution: FrontierResolution.supplies),
      isTrue,
    );
    t.supplied[food] = 32;
    final copy = SettlementRegion.decode(r.encode()), town = copy.capital;
    final fair = copy.initiatives(t.siteId)!;
    runUntil(copy, () => copy.fairSeason(town) > fair.fairSeason, limit: 1000);
    for (var i = 0; i < 40; i++) {
      copy.update(.05);
    }
    expect(town.supplied[food], 32);
    expect(fair.fairImports, 3);
    expect(copy.fairOpen(town), isFalse);
    expect(SettlementRegion.decode(copy.encode()).encode(), copy.encode());
    paint(town.colony, Tool.market, stall);
    runUntil(copy, () => copy.market(town) != null);
    expect(copy.bookFair(town, FairMerchant.grocer), isFalse);
    runUntil(copy, () => fair.fairStock == 0);
    expect(town.supplied[food], 32);
    expect(fair.fairSales, 0);
    expect(fair.fairImports, 0);
    expect(SettlementRegion.decode(copy.encode()).encode(), copy.encode());
  });

  test(
    'the old post-fair overflow can be reopened only with evidence of a return',
    () {
      final (r, find) = fairTown();
      final t = r.capital;
      r.exploreFrontier(find, resolution: FrontierResolution.supplies);
      runUntil(r, () => r.fairSeason(t) > 0, limit: 1000);
      for (var i = 0; i < 40; i++) {
        r.update(.05);
      }
      final raw = jsonDecode(r.encode());
      final supplies = raw['towns'][0]['supplied'];
      supplies['provisions'] = 35;
      final checkpoint = SettlementRegion.decodeCheckpoint(jsonEncode(raw));
      expect(checkpoint.recovered, isTrue);
      final copy = checkpoint.region;
      expect(
        SettlementRegion.decodeCheckpoint(copy.encode()).recovered,
        isFalse,
      );
      expect(copy.capital.supplied[food], 32);
      expect(copy.initiatives(t.siteId)!.fairImports, 3);
      expect(SettlementRegion.decode(copy.encode()).encode(), copy.encode());
      supplies['provisions'] = 36;
      expect(
        () => SettlementRegion.decode(jsonEncode(raw)),
        throwsFormatException,
      );
      supplies['provisions'] = 35;
      raw['history'] = [];
      expect(
        () => SettlementRegion.decode(jsonEncode(raw)),
        throwsFormatException,
      );
      raw.remove('initiatives');
      expect(
        () => SettlementRegion.decode(jsonEncode(raw)),
        throwsFormatException,
      );
    },
  );

  test('a cache respects incoming freight and a full legacy store sends cargo back', () {
    final r = commerceFixture();
    runUntil(
      r,
      () => r.shipments.values.any((s) => s.state == ShipmentState.unloading),
    );
    final ship = r.shipments.values.firstWhere(
      (s) => s.state == ShipmentState.unloading,
    );
    r.enableTrade(ship.route, false);
    final town = r.towns[ship.destination]!, source = r.towns[ship.origin]!;
    final paid = source.exportsEarned, initial = cash(r) - minted(r);
    expect(ship.good, isNot(TradeGood.wares));
    final find = FrontierFind(
      town.siteId,
      -1,
      const Cell(4, 16),
      ship.good == food ? FrontierKind.treasure : FrontierKind.ruins,
    );
    town.supplied[ship.good] = 32 - ship.quantity;
    expect(r.frontierSupplyAmount(find), 0);
    town.supplied[ship.good] = 32;
    r.nextSupplyAt = r.clock + 1500;
    final copy = SettlementRegion.decode(r.encode());
    final cargo = copy.shipments[ship.id]!;
    runUntil(copy, () => cargo.returning || cargo.terminal);
    expect(cargo.returning, isTrue);
    expect(SettlementRegion.decode(copy.encode()).encode(), copy.encode());
    runUntil(copy, () => cargo.terminal, limit: 850);
    expect(cargo.state, ShipmentState.returned);
    expect(copy.towns[ship.destination]!.supplied[ship.good], 32);
    expect(copy.towns[ship.origin]!.exportsEarned, paid);
    expect(cash(copy) - minted(copy), initial);
    expect(SettlementRegion.decode(copy.encode()).encode(), copy.encode());
  });
}
