import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'goal11_trade_test.dart' show runUntil;
import 'habitat_fixture.dart';

const food = TradeGood.provisions,
    wares = TradeGood.wares,
    merchant = VisitorRole.merchant;

SettlementRegion openMarket() {
  final r = habitatTown(PlayMode.survival, populated: false),
      c = r.capital.colony;
  paint(c, Tool.market, const Cell(6, 16));
  paint(c, Tool.cottage, const Cell(2, 14), const Cell(5, 14));
  r.setSpeed(1);
  runUntil(r, () => r.market(r.capital) != null);
  r.nextSupplyAt = r.clock;
  return r;
}

void main() {
  test('Provisions wait through the full benefit and a mid-meal reload', () {
    final r = openMarket(), town = r.capital;
    town.supplied[food] = 3;
    r.update(.05);
    expect(town.supplied[food], 2);
    final end = town.provisionBenefitUntil;
    expect(end, closeTo(r.clock + 60, .0001));
    expect(town.colony.regionalMood!(), 3);
    runUntil(r, () => r.clock + 30.01 >= end);
    final copy = SettlementRegion.decode(r.encode(compactTerrain: true));
    for (final game in [r, copy]) {
      runUntil(game, () => game.clock >= end - 28);
      expect(game.capital.provisionBenefitUntil, end);
      expect(game.capital.supplied[food], 2);
      runUntil(game, () => game.capital.supplied[food]! < 2);
      expect(game.clock + 1e-9, greaterThanOrEqualTo(end));
      expect(game.capital.colony.regionalMood!(), 3);
    }
    expect(copy.encode(), r.encode());
  });

  test('no crate or history entry for an invitation already due', () {
    final r = openMarket(), t = r.capital, c = t.colony;
    t.supplied[wares] = 2;
    final next = c.nextVisitorAt = r.clock + 2;
    c.visitorCooldown[merchant] = r.clock + 1;
    r.update(.05);
    expect(t.supplied[wares], 2);
    expect(c.nextVisitorAt, next);
    expect(r.history.any((f) => f['kind'] == 'merchant-opportunity'), isFalse);
    runUntil(r, () => c.visits.values.any((v) => v.role == merchant));
    expect(t.supplied[wares], 2);
  });

  test('a closed arrival lane keeps Wares until visitors can return', () {
    final r = openMarket(), t = r.capital, c = t.colony;
    t.supplied[wares] = 2;
    final before = c.visitorEarned;
    c.arrivalAvailable = () => false;
    final scheduled = c.nextVisitorAt = r.clock + 90;
    final eligible = c.visitorCooldown[merchant] = r.clock + 120;
    r.update(.05);
    expect(t.supplied[wares], 2);
    expect(c.nextVisitorAt, scheduled);
    expect(c.visitorCooldown[merchant], eligible);
    c.arrivalAvailable = () => true;
    r.nextSupplyAt = r.clock;
    r.update(.05);
    expect(t.supplied[wares], 1);
    expect(c.nextVisitorAt, lessThan(scheduled));
    expect(c.visitorCooldown[merchant], lessThan(eligible));
    expect(c.visitorEarned, before);
    expect(
      r.history.where((f) => f['kind'] == 'merchant-opportunity'),
      hasLength(1),
    );
    final copy = SettlementRegion.decode(r.encode());
    for (final game in [r, copy]) {
      runUntil(game, () => game.capital.colony.visitorEarned > before);
    }
    expect(copy.encode(), r.encode());
  });
}
