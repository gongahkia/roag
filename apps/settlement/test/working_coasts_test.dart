import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/outdoor_animals.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/settlement_game.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show ordinaryClimate, paint;
import 'goal12_society_biome_test.dart' show biomeTown;

void preparePlot(Colony c, Cell cell) {
  final lot = c.world.at(cell);
  if (lot.terrain == Terrain.marsh ||
      lot.terrain == Terrain.forest ||
      lot.scenery == Scenery.oak) {
    paint(c, Tool.clear, cell);
  }
}

({Cell fish, Cell cargo, Cell access}) buildCoast(
  Colony c, {
  bool fishing = true,
}) {
  final y =
      List.generate(
        c.world.height,
        (i) => i,
      ).where((y) => c.world.reachesSea(Cell(3, y))).last +
      1;
  for (var row = 14; row >= y; row--) {
    final cell = Cell(3, row);
    preparePlot(c, cell);
    paint(c, Tool.path, cell);
  }
  final fish = Cell(2, y), cargo = Cell(4, y);
  preparePlot(c, cargo);
  if (fishing) {
    preparePlot(c, fish);
    paint(c, Tool.fishingWharf, fish);
  }
  paint(c, Tool.cargoWharf, cargo);
  paint(c, Tool.cottage, const Cell(2, 16), const Cell(5, 16));
  return (fish: fish, cargo: cargo, access: Cell(3, y));
}

void main() {
  test('an inland pocket supports fishing and a bridge cuts a tidal inlet from sailing', () {
    final world = Landscape(5, 7, 7, [
      for (var y = 0; y < 7; y++)
        for (var x = 0; x < 7; x++)
          Lot(
            terrain: x == 3 && y <= 4 || x == 5 && y == 5
                ? Terrain.water
                : Terrain.ground,
            path: y == 3 && x <= 2 || y == 2 && (x == 2 || x == 4),
          ),
    ], generation: const GenerationInfo('5', EnvironmentPreset.saltCoast, 0));
    const inlet = Cell(3, 4), pond = Cell(5, 5);
    expect(world.reachesSea(inlet), isTrue);
    expect(world.berth(const Cell(4, 5)), pond);
    expect(world.reachesSea(pond), isFalse);
    expect(world.courseToSea(inlet).last, const Cell(3, 0));
    final bridge = evaluateBridge(world, const Cell(2, 2), const Cell(4, 2));
    expect(bridge.valid, isTrue);
    expect(bridge.after!.oceanWater, contains(inlet));
    expect(bridge.after!.reachesSea(inlet), isFalse);
    expect(bridge.after!.navigableWater(inlet), isTrue);
  });

  test(
    'a coastal road charts the harbour and two staffed Wharves open trade',
    () {
      final r =
          const WorldDraft(
              '5',
              EnvironmentPreset.saltCoast,
              PlayMode.creative,
            ).createRegion()
            ..politicsVersion = 1
            ..setSpeed(1);
      final shore = r.capital.colony;
      final dock = buildCoast(shore);
      const offshore = RegionalCommerce.offshoreSite;
      final game = SettlementGame(shore, (_) {})..inspectBuilding(dock.cargo);
      expect(r.discovered, isNot(contains(offshore)));
      expect(r.harbour(r.capital, staffed: true), isNull);
      r.update(.05);
      expect(r.discovered, contains(offshore));
      expect(r.harbour(r.capital, staffed: true), isNull);
      expect(r.charterTradePost(offshore), isTrue);
      final destination = r.towns[offshore]!;
      buildCoast(destination.colony, fishing: false);
      expect(r.tradeRoutes, isEmpty);
      for (var i = 0; i < 1200 && r.tradeRoutes.isEmpty; i++) {
        r.update(.05);
      }
      expect(r.tradeRoutes, hasLength(1));
      expect(r.harbour(r.capital, staffed: true), isNotNull);
      expect(r.harbour(destination, staffed: true), isNotNull);
      expect(game.inspection, contains('1 work position\n'));
      expect(game.inspection, contains('0.15 coin/second'));
      expect(game.inspection, contains('automatically chart'));
      expect(game.inspection, contains('staffed Cargo Wharf at each port'));
      expect(game.inspection, isNot(contains('in the Region map')));
      game.inspectBuilding(dock.fish);
      expect(game.inspection, contains('0.225 coin/second'));
    },
  );

  for (final mode in PlayMode.values) {
    test('${mode.label} charts, staffs and settles a real sea shipment', () {
      final r = WorldDraft(
        '5',
        EnvironmentPreset.saltCoast,
        mode,
      ).createRegion();
      final source = r.capital.colony;
      final start = source.session.money;
      final port = buildCoast(source);
      final crab = OutdoorAnimal.crab;
      final sighting = List.generate(
        16,
        (clock) => crab.pose(
          world: source.world,
          home: port.fish,
          approach: port.access,
          id: source.world.at(port.fish).placeId!,
          clock: clock.toDouble(),
        ),
      ).nonNulls.first;
      final beach = Cell(
        (sighting.feet.dx / 12).floor(),
        (sighting.feet.dy / 12).floor(),
      );
      expect(source.world.occupied(beach), isFalse);
      expect(source.world.navigableWater(beach), isFalse);
      expect(beach.neighbours.any(source.world.oceanWater.contains), isTrue);
      if (mode == PlayMode.creative) {
        expect(source.session.money, start);
      } else {
        expect(source.session.money, lessThan(start));
      }
      expect(r.chartHarbour('site-00'), isTrue);
      expect(r.chartHarbour('site-00'), isFalse);
      final charted = r.encode();
      expect(SettlementRegion.decode(charted).encode(), charted);

      // Establish the normal founding milestone, then exercise the real founding and dispatch APIs.
      if (mode == PlayMode.survival) r.capital.stage = DevelopmentStage.village;
      expect(r.found(RegionalCommerce.offshoreSite), isTrue);
      final receiver = r.towns[RegionalCommerce.offshoreSite]!.colony;
      final destination = buildCoast(receiver, fishing: false);
      expect(r.connectTrade('site-00', RegionalCommerce.offshoreSite), isTrue);
      final route = r.tradeRoutes.values.single;
      final lane = r.seaLane(route.a, route.b)!;
      expect(r.freightPath(route.a, route.b), [lane.id]);
      expect(r.freightPath('site-01', route.b), isNull);

      r.setSpeed(1);
      RegionalShipment? vessel;
      for (var i = 0; i < 3600 && vessel == null; i++) {
        r.update(.05);
        vessel = r.shipments.values
            .where((s) => s.state == ShipmentState.transit && s.progress > 1)
            .firstOrNull;
      }
      expect(vessel?.maritime, isTrue);
      expect(vessel!.path, [lane.id]);
      expect(vessel.good, TradeGood.provisions);
      expect(r.capital.produced[TradeGood.provisions], greaterThan(2));
      final checkpoint = r.encode();
      expect(SettlementRegion.decode(checkpoint).encode(), checkpoint);

      // Knock out the receiving approach. An in-flight vessel holds position until it reopens.
      paint(receiver, Tool.remove, destination.access);
      final progress = vessel.progress;
      expect(r.connectionReason(lane), isNotNull);
      for (var i = 0; i < 100; i++) {
        r.update(.05);
      }
      expect(vessel.progress, progress);
      expect(route.deliveries, 0);
      paint(receiver, Tool.path, destination.access);
      expect(r.connectionReason(lane), isNull);
      for (var i = 0; i < 3400 && !vessel.terminal; i++) {
        r.update(.05);
      }
      expect(vessel.state, ShipmentState.delivered);
      expect(route.value, vessel.price);
      expect(r.capital.exportsEarned, vessel.price);
      expect(
        r.towns[RegionalCommerce.offshoreSite]!.importsSpent,
        vessel.price,
      );

      paint(source, Tool.remove, port.access);
      expect(r.freightPath(route.a, route.b), isNull);
      final saved = r.encode();
      expect(SettlementRegion.decode(saved).encode(), saved);
    });
  }

  test('wetland and cave wildlife retain their distinct native bodies after reload', () {
    final wet = biomeTown(EnvironmentPreset.wetlands);
    final waterColony = ordinaryClimate(wet.capital.colony);
    waterColony.incidentMode = IncidentMode.standard;
    waterColony.session.world = waterColony.world.replace(
      const Cell(2, 17),
      const Lot(terrain: Terrain.marsh),
    );
    waterColony.reconcile(waterColony.session.world);
    final farm = waterColony.places(Place.garden).first.key;
    expect(
      waterColony.startIncident(
        IncidentKind.wildlife,
        target: farm,
        fixture: true,
      ),
      isTrue,
    );
    expect(waterColony.incident!.animal!.bodyId, 'marsh-snake-body-v1');
    expect(SettlementRegion.decode(wet.encode()).encode(), wet.encode());

    final caves = biomeTown(EnvironmentPreset.caverns),
        c = caves.capital.colony;
    c.incidentMode = IncidentMode.standard;
    final mine = c.places(Place.mineralWorks).first.key;
    expect(
      c.startIncident(IncidentKind.caveBats, target: mine, fixture: true),
      isTrue,
    );
    expect(c.incident!.animal!.bodyId, 'cave-spider-body-v1');
    expect(SettlementRegion.decode(caves.encode()).encode(), caves.encode());
  });
}
