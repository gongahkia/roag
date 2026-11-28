import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/colony.dart' show LivingVisitors;
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_generation.dart';

import 'colony_test.dart' show advance, ordinaryClimate, paint;
import 'goal12_discovery_test.dart' show discoveryRegion, runRegion;

void main() {
  test('animal yards earn Provisions only through reachable work', () {
    final r = discoveryRegion(), c = ordinaryClimate(r.capital.colony);
    for (final (tool, cell) in [
      (Tool.pasture, const Cell(2, 16)),
      (Tool.chickenCoop, const Cell(5, 16)),
    ]) {
      paint(c, tool, cell);
      expect(c.jobs(c.world.at(cell).placeId!), 0);
    }
    runRegion(r, 15);
    expect(r.capital.produced[TradeGood.provisions], 0);
    expect(c.workEarned, 0);

    paint(c, Tool.cottage, const Cell(2, 14), const Cell(5, 14));
    runRegion(r, 55);
    for (final cell in [const Cell(2, 16), const Cell(5, 16)]) {
      final id = c.world.at(cell).placeId!;
      expect(c.jobs(id), 1);
      expect(c.session.condition(id).productive, greaterThan(0));
    }
    final produced = r.capital.produced[TradeGood.provisions]!;
    expect(produced, greaterThanOrEqualTo(2));
    expect(c.workEarned, greaterThan(0));

    paint(c, Tool.remove, const Cell(1, 15));
    runRegion(r, 30);
    expect(r.capital.produced[TradeGood.provisions], produced);
  });

  test(
    'outdoor venues get real visitors and survive a regional save round trip',
    () {
      final r = discoveryRegion(), c = ordinaryClimate(r.capital.colony);
      const well = Cell(2, 16), kennel = Cell(6, 16);
      final openingMoney = c.session.money;
      paint(c, Tool.wellCourt, well);
      paint(c, Tool.kennel, kennel);
      expect(
        c.session.money,
        openingMoney -
            Rules.cost(Tool.wellCourt.name) -
            Rules.cost(Tool.kennel.name),
      );
      final wellId = c.world.at(well).placeId!;
      final kennelId = c.world.at(kennel).placeId!;
      expect(c.capacity(wellId), 4);
      expect(c.capacity(kennelId), 2);
      expect(r.capital.townRequirements[2], isTrue);

      paint(c, Tool.cottage, const Cell(2, 14), const Cell(6, 14));
      r.setSpeed(1);
      final visited = <String>{};
      for (var i = 0; i < 2400 && visited.length < 2; i++) {
        r.update(.05);
        for (final id in [wellId, kennelId]) {
          if (c.occupancy(id) > 0) visited.add(id);
        }
      }
      expect(visited, {wellId, kennelId});
      final saved = r.encode();
      expect(SettlementRegion.decode(saved).encode(), saved);
    },
  );

  test('new outdoor tools respect access, biome and Creative pricing', () {
    final r = discoveryRegion(), c = r.capital.colony;
    final cavern = WorldGeneration.create('202', EnvironmentPreset.caverns);
    const places = {
      Tool.wellCourt: Cell(2, 16),
      Tool.kennel: Cell(3, 16),
      Tool.pasture: Cell(4, 16),
      Tool.chickenCoop: Cell(5, 16),
    };
    final openingMoney = c.session.money;
    r.setFreeBuild(true);
    for (final entry in places.entries) {
      expect(evaluate(cavern, entry.key, entry.value).valid, isFalse);
      expect(evaluate(c.world, entry.key, const Cell(2, 13)).valid, isFalse);
      paint(c, entry.key, entry.value);
    }
    expect(c.session.money, openingMoney);
    expect(c.session.undo(), isTrue);
    expect(c.session.world.at(places[Tool.chickenCoop]!).place, isNull);
  });

  test(
    'apiaries boost only neighbouring Farms during actual warm-weather work',
    () {
      final r = discoveryRegion(), c = ordinaryClimate(r.capital.colony);
      const near = Cell(3, 16), far = Cell(7, 16), hive = Cell(4, 16);
      paint(c, Tool.garden, near);
      paint(c, Tool.garden, far);
      paint(c, Tool.apiary, hive);
      final nearId = c.world.at(near).placeId!;
      final farId = c.world.at(far).placeId!;
      final hiveId = c.world.at(hive).placeId!;
      expect(c.pollinated(nearId), isFalse);
      paint(c, Tool.cottage, const Cell(2, 14), const Cell(6, 14));
      r.setSpeed(1);
      for (var i = 0; i < 900 && c.workers(hiveId) == 0; i++) {
        r.update(.05);
      }
      expect(c.workers(hiveId), 1);
      expect(c.pollinated(nearId), isTrue);
      expect(c.pollinated(farId), isFalse);
      expect(
        c.workMultiplier(nearId),
        closeTo(1 + Rules.pollinationBonus, 1e-9),
      );
      c.climate = Climate(
        c.world.seed,
        calendar: const Calendar(initialSeason: Season.winter),
        fixedWeather: WeatherKind.clear,
      );
      expect(c.pollinated(nearId), isFalse);
      expect(c.workMultiplier(nearId), .8);
    },
  );

  test('two Forge jobs generate regional Crafted Wares through work', () {
    final r = discoveryRegion(), c = ordinaryClimate(r.capital.colony);
    const forge = Cell(3, 16);
    paint(c, Tool.forge, forge);
    runRegion(r, 15);
    expect(r.capital.produced[TradeGood.wares], 0);
    paint(c, Tool.cottage, const Cell(3, 14), const Cell(4, 14));
    runRegion(r, 35);
    expect(c.jobs(c.world.at(forge).placeId!), 2);
    expect(r.capital.produced[TradeGood.wares], greaterThan(0));
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });

  test(
    'a working Loading Yard speeds real Markets handling regional cargo',
    () {
      final c = ordinaryClimate(discoveryRegion().capital.colony);
      const market = Cell(2, 16), yard = Cell(3, 16);
      paint(c, Tool.market, market);
      paint(c, Tool.loadingYard, yard);
      final marketId = c.world.at(market).placeId!;
      final yardId = c.world.at(yard).placeId!;
      expect(c.freightServiceRate(marketId), 1);
      paint(c, Tool.cottage, const Cell(2, 14), const Cell(3, 14));
      for (
        var i = 0;
        i < 900 && !(c.workers(yardId) > 0 && c.staffed(marketId));
        i++
      ) {
        advance(c, .05);
      }
      expect(c.freightServiceRate(marketId), Rules.loadingYardRate);
      expect(c.staffed(marketId), isTrue);
      final visit = c.startFreight(
        'test-freight',
        marketId,
        exporting: true,
        entry: c.placeAccess(marketId),
      )!;
      for (var i = 0; i < 40 && c.visits[visit]!.progress == 0; i++) {
        advance(c, .05);
      }
      expect(
        c.visits[visit]!.progress,
        closeTo(.05 * Rules.loadingYardRate, 1e-9),
      );
      paint(c, Tool.remove, yard);
      expect(c.freightServiceRate(marketId), 1);
    },
  );
}
