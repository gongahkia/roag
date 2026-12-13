import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/rules.dart';

import 'colony_test.dart' show advance, ordinaryClimate, paint;

const fork = Cell(9, 15), lantern = Cell(9, 14), road = Cell(7, 15);

Colony longLane({bool inn = false, bool resident = false}) {
  final colony = ordinaryClimate(
    Colony(LandscapeSession(Landscape.create(202))),
  );
  paint(colony, Tool.path, road, const Cell(17, 15));
  paint(colony, Tool.path, const Cell(9, 16));
  paint(colony, Tool.market, const Cell(17, 14));
  if (inn) paint(colony, Tool.inn, const Cell(7, 14));
  if (resident) paint(colony, Tool.cottage, const Cell(7, 16));
  return colony;
}

Visit dispatch(Colony colony, {Cell? entry}) {
  colony.clock = Rules.nightStart + 1;
  final market = colony.places(Place.market).single.key;
  final id = colony.startFreight(
    'shipment-1',
    market,
    exporting: true,
    entry: entry,
  );
  return colony.visits[id]!;
}

void main() {
  test(
    'actual crossings wear dirt paths and retain their dry speed in a save',
    () {
      final colony = longLane();
      final resident = Resident(
        'home-test',
        const Cell(6, 15),
        Activity.returning,
      );
      final normal = colony.walkingSpeed(resident, road);
      for (var i = 1; i <= Rules.wornRoadTrips; i++) {
        colony.moveSegment(resident, road, 2, normal);
        expect(colony.roadTravel.worn(road), i == Rules.wornRoadTrips);
        resident
          ..cell = const Cell(6, 15)
          ..x = 6.5;
      }
      expect(colony.walkingSpeed(resident, road), closeTo(normal * 1.10, 1e-9));
      final restored = Colony.decode(colony.encode());
      expect(restored.roadTravel.worn(road), isTrue);
      restored.climate = Climate(
        restored.world.seed,
        fixedWeather: WeatherKind.rain,
      );
      colony.climate = restored.climate;
      paint(colony, Tool.stoneRoad, road);
      expect(colony.roadTravel.worn(road), isFalse);
      expect(
        restored.walkingSpeed(resident, road),
        lessThan(colony.walkingSpeed(resident, road)),
      );
      paint(restored, Tool.remove, road);
      paint(restored, Tool.path, road);
      expect(restored.roadTravel.worn(road), isFalse);
    },
  );

  test(
    'an unlit fork stops a long journey until dawn or a lantern is built',
    () {
      final colony = longLane(inn: true);
      final visit = dispatch(colony);
      advance(colony, 9);
      expect(visit.waitingForDawn, isTrue);
      expect(visit.actor.cell, const Cell(8, 15));
      expect(colony.jobs(colony.places(Place.inn).single.key), 0);
      final restored = Colony.decode(colony.encode());
      advance(restored, 20);
      expect(restored.visits[visit.id]!.actor.cell.x, greaterThan(fork.x));

      paint(colony, Tool.roadLantern, lantern);
      expect(colony.roadTravel.lit(colony.world, fork), isTrue);
      advance(colony, 2);
      expect(visit.actor.cell.x, greaterThanOrEqualTo(fork.x));
      expect(visit.waitingForDawn, isFalse);
      expect(colony.phase, 'Night');
    },
  );

  test('staffed inns shelter travellers, then freight resumes after dawn', () {
    final colony = longLane(inn: true, resident: true);
    final inn = colony.places(Place.inn).single.key;
    advance(colony, 12);
    expect(colony.jobs(inn), 1);
    final visit = dispatch(colony);
    advance(colony, 9);
    expect(visit.overnightInn, inn);
    expect(visit.actor.cell, colony.placeAccess(inn));
    expect(visit.actor.moving, isFalse);
    expect(visit.progress, 0);
    final restored = Colony.decode(colony.encode());
    expect(restored.encode(), colony.encode());
    final next = restored.visits[visit.id]!;
    for (var i = 0; i < 500 && next.actor.cell.x <= fork.x; i++) {
      advance(restored, .05);
    }
    expect(next.overnightInn, isNull);
    expect(next.actor.cell.x, greaterThan(fork.x));
    expect(next.restedJourney, isTrue);
    expect(next.freight, 'shipment-1');
  });

  test('a short errand can still cross an unlit fork at night', () {
    final colony = longLane();
    final visit = dispatch(colony, entry: const Cell(8, 15));
    advance(colony, 2);
    expect(visit.actor.cell.x, greaterThan(fork.x));
    expect(visit.waitingForDawn, isFalse);
    expect(colony.phase, 'Night');
  });

  test('a lit bank lets travellers finish a complete bridge crossing', () {
    const water = Lot(grass: 0, terrain: Terrain.water);
    final world = Landscape.create(202)
        .replace(const Cell(10, 15), water)
        .replace(const Cell(11, 15), water);
    final colony = ordinaryClimate(Colony(LandscapeSession(world)));
    paint(colony, Tool.path, road, const Cell(9, 15));
    paint(colony, Tool.bridge, const Cell(9, 15), const Cell(12, 15));
    paint(colony, Tool.path, const Cell(12, 15), const Cell(17, 15));
    paint(colony, Tool.market, const Cell(17, 14));
    final visit = dispatch(colony);
    advance(colony, 9);
    expect(visit.actor.cell, const Cell(9, 15));
    expect(visit.waitingForDawn, isTrue);
    paint(colony, Tool.roadLantern, lantern);
    advance(colony, 3);
    expect(visit.actor.cell.x, greaterThan(11));
    expect(visit.waitingForDawn, isFalse);
  });
}
