import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';

import 'colony_test.dart' show advance, ordinaryClimate, paint;
import 'goal11_trade_test.dart' show commerceFixture, runUntil, cash, minted;

bool plan(Colony town, Tool tool, Cell start, [Cell? end]) {
  town.construction.begin(tool, start);
  if (end != null) town.session.stroke!.paintTo(end);
  return town.construction.queueStroke();
}

void main() {
  test(
    'regional loading validates nested towns and keeps migration metadata',
    () {
      final region = commerceFixture();
      final text = region.encode(compactTerrain: true);
      final checkpoint = SettlementRegion.decodeCheckpoint(text);
      expect(checkpoint.schema, SettlementRegion.schema);
      expect(checkpoint.hasDiscoveries, isTrue);
      expect(checkpoint.region.encode(compactTerrain: true), text);
      final raw = jsonDecode(text);
      final town = raw['towns'].first;
      final data = town['colony'];
      town['colony'] = jsonEncode(data);
      expect(
        () => SettlementRegion.decode(jsonEncode(raw)),
        throwsFormatException,
      );
      town['colony'] = data;
      data['padding'] = 'x' * 2000000;
      expect(
        () => SettlementRegion.decode(jsonEncode(raw)),
        throwsFormatException,
      );
    },
  );

  Colony founding() =>
      ordinaryClimate(Colony(LandscapeSession(Landscape.create())));

  test('a severed approach checkpoints immediately and the founding crew resumes after repair', () {
    final town = founding();
    const site = Cell(6, 14), cut = Cell(4, 15);
    expect(plan(town, Tool.cottage, site), isTrue);
    advance(town, .3);
    expect(town.construction.charterWorker!.route, contains(cut));
    paint(town, Tool.remove, cut);
    final saved = town.encode();
    final copy = Colony.decode(saved);
    expect(copy.encode(), saved);
    advance(copy, 10);
    expect(copy.world.at(site).cottage, isNull);
    expect(plan(copy, Tool.path, cut), isTrue);
    advance(copy, 24);
    expect(copy.world.at(site).cottage, isNotNull);
    expect(copy.construction.orders, isEmpty);
  });

  test('a worker who lost their home relinquishes the site before saving', () {
    final town = founding();
    const home = Cell(2, 14), site = Cell(6, 14);
    paint(town, Tool.cottage, home);
    advance(town, 8);
    expect(plan(town, Tool.workshop, site), isTrue);
    advance(town, .2);
    expect(town.construction.worker, same(town.people.values.single));
    paint(town, Tool.remove, home);
    final copy = Colony.decode(town.encode());
    expect(copy.construction.worker, isNull);
    advance(copy, 20);
    expect(copy.world.at(site).place, Place.workshop);
  });

  test('cancelling an approach refunds once and dependent plans can recover after reload', () {
    final town = founding();
    const start = Cell(8, 15), end = Cell(11, 15), site = Cell(11, 14);
    expect(plan(town, Tool.path, start, end), isTrue);
    expect(plan(town, Tool.cottage, site), isTrue);
    advance(town, .4);
    final money = town.session.money;
    final price = town.construction.active!.intent.price;
    expect(town.construction.cancelAt(start), isTrue);
    expect(town.construction.cancelAt(start), isFalse);
    expect(town.session.money, money + price);
    final copy = Colony.decode(town.encode());
    advance(copy, 10);
    expect(copy.construction.orders, hasLength(4));
    expect(plan(copy, Tool.path, start), isTrue);
    advance(copy, 36);
    expect(copy.construction.orders, isEmpty);
    expect(copy.world.at(site).cottage, isNotNull);
  });

  test(
    'an orphaned worker cannot be stranded by a missing construction board',
    () {
      final town = founding();
      paint(town, Tool.cottage, const Cell(2, 14));
      advance(town, 8);
      expect(plan(town, Tool.workshop, const Cell(6, 14)), isTrue);
      advance(town, .2);
      expect(town.construction.worker!.activity, Activity.constructionTravel);
      final raw = jsonDecode(town.encode());
      raw['colony'].remove('construction');
      expect(() => Colony.decode(jsonEncode(raw)), throwsFormatException);
    },
  );

  test(
    'an interrupted unloading survives checkpoints and returns the escrow once',
    () {
      var r = commerceFixture();
      runUntil(
        r,
        () => r.shipments.values.any((s) => s.state == ShipmentState.unloading),
      );
      final s = r.shipments.values.firstWhere(
        (s) => s.state == ShipmentState.unloading,
      );
      final balance = cash(r) - minted(r);
      r.enableTrade(s.route, false);
      paint(r.towns[s.destination]!.colony, Tool.remove, const Cell(1, 15));
      r = SettlementRegion.decode(r.encode());
      runUntil(r, () => r.shipments[s.id]!.returning, limit: 800);
      r = SettlementRegion.decode(r.encode());
      runUntil(r, () => r.shipments[s.id]!.terminal, limit: 800);
      expect(r.shipments[s.id]!.state, ShipmentState.returned);
      expect(r.tradeRoutes[s.route]!.deliveries, 0);
      expect(cash(r) - minted(r), balance);
      expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    },
  );
}
