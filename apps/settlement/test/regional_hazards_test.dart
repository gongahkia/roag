import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/world_creation.dart';
import 'package:roag_settlement/world_generation.dart';

import 'colony_test.dart' show advance, ordinaryClimate, paint;
import 'goal09_incident_test.dart' show until;
import 'goal11_trade_test.dart' show runUntil;
import 'working_coasts_test.dart' show buildCoast;

const farm = Cell(6, 14), approach = Cell(6, 15);

Colony exposedTown(EnvironmentPreset biome, {Terrain? feature}) {
  var world = WorldGeneration.create('202', biome);
  for (var x = 1; x <= 10; x++) {
    for (var y = 11; y <= 17; y++) {
      world = world.replace(Cell(x, y), Lot(path: y == 15));
    }
  }
  if (feature != null) {
    for (var x = 5; x <= 7; x++) {
      world = world.replace(
        Cell(x, 12),
        Lot(
          terrain: feature,
          scenery: feature == Terrain.forest ? Scenery.oak : Scenery.none,
        ),
      );
    }
  }
  if (feature == Terrain.forest) {
    for (final cell in const [Cell(5, 13), Cell(7, 13)]) {
      world = world.replace(
        cell,
        const Lot(terrain: Terrain.forest, scenery: Scenery.oak),
      );
    }
  }
  if (biome == EnvironmentPreset.emberlands) {
    world = world.replace(const Cell(8, 14), const Lot(terrain: Terrain.water));
  }
  final c = ordinaryClimate(Colony(LandscapeSession(world)))
    ..incidentMode = IncidentMode.standard
    ..nextIncidentAt = 1e9;
  paint(c, Tool.garden, farm);
  paint(c, Tool.cottage, const Cell(2, 16), const Cell(7, 16));
  return c;
}

void main() {
  for (final (biome, feature, incident, protection) in [
    (
      EnvironmentPreset.river,
      Terrain.water,
      IncidentKind.riverFlood,
      Tool.stoneRoad,
    ),
    (
      EnvironmentPreset.highlands,
      Terrain.rock,
      IncidentKind.rockfall,
      Tool.stoneRoad,
    ),
    (EnvironmentPreset.woodlands, Terrain.forest, IncidentKind.windthrow, null),
    (
      EnvironmentPreset.heatherMoor,
      Terrain.marsh,
      IncidentKind.bogRoad,
      Tool.causeway,
    ),
  ]) {
    test(
      '${incident.name} closes its local approach and reopens on exact replay',
      () {
        final c = exposedTown(biome, feature: feature);
        final id = c.world.at(farm).placeId!;
        expect(c.startIncident(incident, target: id, fixture: true), isTrue);
        expect(c.world.closures, isEmpty);
        advance(c, 8);
        expect(c.world.closures, contains(approach));
        final checkpoint = c.encode();
        final resumed = Colony.decode(checkpoint);
        expect(resumed.encode(), checkpoint);
        expect(resumed.world.closures, c.world.closures);
        advance(c, 48);
        advance(resumed, 48);
        expect(c.incident, isNull);
        expect(c.world.closures, isEmpty);
        expect(c.incidentHistory.single.kind, incident.name);
        expect(resumed.encode(), c.encode());
        if (incident == IncidentKind.windthrow) {
          final cleared = exposedTown(biome, feature: feature);
          expect(cleared.startIncident(incident, fixture: true), isTrue);
          advance(cleared, 8);
          paint(cleared, Tool.clear, const Cell(5, 13));
          paint(cleared, Tool.clear, const Cell(7, 13));
          advance(cleared, 2);
          expect(cleared.incident, isNotNull);
          expect(cleared.world.closures, isNot(contains(approach)));
        }
        if (protection != null) {
          final prepared = exposedTown(biome, feature: feature);
          paint(prepared, protection, approach);
          expect(prepared.startIncident(incident, fixture: true), isTrue);
          advance(prepared, 10);
          expect(prepared.world.closures, isNot(contains(approach)));
        }
      },
    );
  }

  for (final kind in [IncidentKind.drySpell, IncidentKind.harvestFrost]) {
    test('${kind.name} reduces only the affected Farm’s output', () {
      final c = exposedTown(EnvironmentPreset.plains);
      const spared = Cell(8, 14);
      paint(c, Tool.garden, spared);
      final target = c.world.at(farm).placeId!,
          other = c.world.at(spared).placeId!;
      expect(c.startIncident(kind, target: target, fixture: true), isTrue);
      advance(c, 8);
      expect(c.harvestIncidentMultiplier(target), .6);
      expect(c.harvestIncidentMultiplier(other), 1);
      expect(c.world.closures, isEmpty);
      if (kind == IncidentKind.drySpell) {
        final next = c.world.replace(
          const Cell(6, 13),
          const Lot(terrain: Terrain.water),
        );
        c.session.world = next;
        c.reconcile(next);
        expect(c.harvestIncidentMultiplier(target), .9);
      }
      final resumed = Colony.decode(c.encode());
      expect(resumed.encode(), c.encode());
      advance(c, 48);
      advance(resumed, 48);
      expect(resumed.encode(), c.encode());
      expect(c.harvestIncidentMultiplier(target), 1);
    });
  }

  test(
    'the incident director selects an exposed river bank after sustained rain',
    () {
      final c = exposedTown(EnvironmentPreset.river, feature: Terrain.water);
      c.climate = Climate(c.world.seed, fixedWeather: WeatherKind.rain);
      advance(c, 454);
      c.workEarned = 3000;
      final checkpoint = c.encode();
      final outcomes = <IncidentKind>{};
      for (var seed = 1; seed <= 30; seed++) {
        final run = Colony.decode(checkpoint)
          ..nextIncidentAt = c.clock
          ..incidentRng = seed;
        advance(run, .1);
        if (run.incident case final event?) {
          expect(event.origin, 'scheduled');
          outcomes.add(event.kind);
        }
      }
      expect(outcomes, contains(IncidentKind.riverFlood));
      expect(outcomes, isNot(contains(IncidentKind.flood)));
    },
  );

  test('a trained guard at the pier turns away a suspicious sail', () {
    final r = const WorldDraft(
      '5',
      EnvironmentPreset.saltCoast,
      PlayMode.survival,
    ).createRegion();
    final c = ordinaryClimate(r.capital.colony)..nextIncidentAt = 1e9;
    final coast = buildCoast(c);
    final post = c.world.cells.firstWhere((cell) {
      if (!c.session.preview(Tool.watchpost, cell).valid) return false;
      final road = c.world.access(cell)!;
      return c.travelDistance(road, coast.access) <= 4;
    });
    paint(c, Tool.watchpost, post);
    until(
      c,
      () => c.people.values.any(
        (r) =>
            r.activity == Activity.working &&
            c.kind(r.workId) == Place.watchpost &&
            c.ready(r),
      ),
    );
    final fishery = c.world.at(coast.fish).placeId!;
    expect(
      c.startIncident(IncidentKind.piracy, target: fishery, fixture: true),
      isTrue,
    );
    until(c, () => c.incident == null, 300);
    expect(c.incidentHistory.last.outcome, contains('harbour watch'));
    expect(c.placeAccess(fishery), coast.access);
  });

  for (final kind in [IncidentKind.piracy, IncidentKind.harbourGale]) {
    test(
      '${kind.name} pauses a real sea shipment and resumes without double charging',
      () {
        final r = const WorldDraft(
          '5',
          EnvironmentPreset.saltCoast,
          PlayMode.survival,
        ).createRegion();
        final c = r.capital.colony;
        buildCoast(c);
        expect(r.chartHarbour('site-00'), isTrue);
        r.capital.stage = DevelopmentStage.village;
        expect(r.found(RegionalCommerce.offshoreSite), isTrue);
        final destination = r.towns[RegionalCommerce.offshoreSite]!.colony;
        buildCoast(destination, fishing: false);
        expect(
          r.connectTrade('site-00', RegionalCommerce.offshoreSite),
          isTrue,
        );
        runUntil(
          r,
          () => r.shipments.values.any((s) => s.state == ShipmentState.transit),
        );
        final shipment = r.shipments.values.firstWhere(
          (s) => s.state == ShipmentState.transit,
        );
        final lane = r.seaLane(shipment.origin, shipment.destination)!;
        final target = c.places(Place.cargoWharf).single.key;
        expect(c.startIncident(kind, target: target, fixture: true), isTrue);
        runUntil(r, () => c.incident?.state == 'disrupted', limit: 15);
        expect(r.connectionReason(lane), contains(kind.regionalTitle!));
        expect(r.freightPath(shipment.origin, shipment.destination), isNull);
        final held = shipment.progress;
        final seller = r.towns[shipment.origin]!;
        final buyer = r.towns[shipment.destination]!;
        final paid = buyer.importsSpent, received = seller.exportsEarned;
        for (var i = 0; i < 40; i++) {
          r.update(.05);
        }
        expect(shipment.progress, held);
        final saved = r.encode();
        expect(SettlementRegion.decode(saved).encode(), saved);
        runUntil(r, () => c.incident == null, limit: 60);
        runUntil(r, () => shipment.terminal);
        expect(shipment.state, ShipmentState.delivered);
        expect(buyer.importsSpent, paid + shipment.price);
        expect(seller.exportsEarned, received + shipment.price);
        expect(c.incidentSpent, 0);
      },
    );
  }
}
