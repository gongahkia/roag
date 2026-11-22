import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/debug_session.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';

import 'colony_test.dart' show paint;
import 'goal11_trade_test.dart' show cash, minted, runUntil, commerceFixture;
import 'goal12_discovery_test.dart' show choose, runRegion;
import 'goal12_society_biome_test.dart' show biomeTown;
import '../tool/scaling_fixture.dart' show scalingTown;

void finish(SettlementRegion r, [double limit = 200]) {
  r.setSpeed(1);
  runUntil(r, () => r.capital.colony.incident == null, limit: limit);
}

void main() {
  test('nonstandard legacy dimensions retain terrain and receive usable surface and cavern approaches', () {
    final world = Landscape(202, 40, 26, [
      for (var y = 0; y < 26; y++)
        for (var x = 0; x < 40; x++) Lot(path: y == 13 && x <= 7),
    ]);
    final original = world.toJson();
    final r = SettlementRegion.fromColony(
      Colony(LandscapeSession(world)),
      progression: ProgressionMode.freeBuild,
    );
    expect(r.capital.colony.world.toJson(), original);
    final shaft = r.geography.neighbours('site-12').single;
    expect(shaft.other('site-12'), 'site-01');
    for (final id in ['site-01', 'site-10', 'site-12']) {
      expect(r.found(id), isTrue);
    }
    expect(r.connectionReason(shaft), isNull);
    final pass = r.geography.neighbours('site-10').single;
    for (final id in [pass.a, pass.b]) {
      final c = r.towns[id]!.colony;
      c.climate = Climate(c.world.seed, fixedWeather: WeatherKind.snow);
      paint(c, Tool.causeway, Cell(1, c.world.arrival.y));
    }
    expect(r.connectionReason(pass), isNull);
    expect(r.capital.colony.world.height, 26);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });
  test('connected Causeways at both entrances keep an actual snowbound regional pass open', () {
    final r = commerceFixture(connect: false);
    expect(r.discover('site-03'), isTrue);
    expect(r.found('site-03'), isTrue);
    choose(r, Discovery.causeway);
    final edge = r.geography.connections.firstWhere((e) => e.id == 'link-1-3');
    for (final id in [edge.a, edge.b]) {
      final c = r.towns[id]!.colony;
      c.climate = Climate(c.world.seed, fixedWeather: WeatherKind.snow);
      paint(c, Tool.stoneRoad, const Cell(1, 15));
    }
    expect(r.connectionReason(edge), contains('snow'));
    paint(r.towns[edge.a]!.colony, Tool.causeway, const Cell(1, 15));
    expect(r.connectionReason(edge), isNotNull);
    final c = r.towns[edge.b]!.colony;
    paint(c, Tool.causeway, const Cell(1, 15));
    expect(r.connectionReason(edge), isNull);
    expect(
      r.geography.path(
        edge.a,
        edge.b,
        known: r.discovered,
        closed: r.closedConnections,
      ),
      [edge.id],
    );
    final copy = SettlementRegion.decode(r.encode());
    expect(copy.encode(), r.encode());
    expect(
      copy.connectionReason(
        copy.geography.connections.firstWhere((e) => e.id == edge.id),
      ),
      isNull,
    );
    paint(c, Tool.remove, const Cell(1, 15));
    expect(r.connectionReason(edge), isNotNull);
    expect(
      r.geography.path(
        edge.a,
        edge.b,
        known: r.discovered,
        closed: r.closedConnections,
      ),
      isNull,
    );
    expect(c.session.undo(), isTrue);
    c.reconcile(c.session.world, restored: true);
    expect(r.connectionReason(edge), isNull);
    expect(r.discoveries, contains(Discovery.causeway));
  });
  test('cold closes actual ordinary approaches, survives reload and reopens with bounded recovery', () {
    final r = biomeTown(EnvironmentPreset.tundra), c = r.capital.colony;
    c.incidentMode = IncidentMode.standard;
    c.climate = Climate(
      c.world.seed,
      environment: EnvironmentPreset.tundra,
      fixedWeather: WeatherKind.snow,
    );
    expect(
      c.startIncident(
        IncidentKind.coldSnap,
        target: c.places(Place.market).first.key,
        fixture: true,
      ),
      isTrue,
    );
    runRegion(r, 12);
    expect(c.world.closures, contains(const Cell(6, 15)));
    expect(c.placeAccess(c.incident!.target), isNull);
    final saved = r.encode(), copy = SettlementRegion.decode(saved);
    expect(copy.encode(), saved);
    runRegion(r, 20);
    runRegion(copy, 20);
    expect(r.encode(), copy.encode());
    paint(c, Tool.stoneRoad, const Cell(6, 15));
    expect(c.world.closures.contains(const Cell(6, 15)), isFalse);
    final damage = c.incident!.damage;
    finish(r);
    expect(c.incidentHistory.last.damage, damage);
    expect(damage, inInclusiveRange(0, 8));
    expect(c.world.closures, isEmpty);
    expect(c.incidentHistory.where((h) => h.kind == 'coldSnap').length, 1);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });
  test('supported cavern roads restore a genuinely obstructed mineral approach during the encounter', () {
    final r = biomeTown(EnvironmentPreset.caverns), c = r.capital.colony;
    c.incidentMode = IncidentMode.standard;
    expect(
      c.startIncident(IncidentKind.caveObstruction, fixture: true),
      isTrue,
    );
    runRegion(r, 12);
    expect(c.world.closures, contains(const Cell(0, 12)));
    expect(c.placeAccess(c.incident!.target), isNull);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    paint(c, Tool.lanternRoad, const Cell(0, 12));
    expect(c.world.closures, isEmpty);
    expect(c.placeAccess(c.incident!.target), isNotNull);
    final damage = c.incident!.damage;
    finish(r);
    expect(c.incidentHistory.last.damage, damage);
    expect(c.incidentHistory.last.outcome, contains('route reopened'));
  });
  test('cavern bats are real bounded actors; lantern access reduces damage without combat orders', () {
    int encounter(bool lit) {
      final r = biomeTown(EnvironmentPreset.caverns), c = r.capital.colony;
      c.incidentMode = IncidentMode.standard;
      final target = c.places(Place.mushroomFarm).first.key;
      if (lit) paint(c, Tool.lanternRoad, const Cell(1, 15), const Cell(7, 15));
      final population = c.people.length;
      expect(
        c.startIncident(IncidentKind.caveBats, target: target, fixture: true),
        isTrue,
      );
      expect(c.incident!.animal!.bodyId, 'bat-body-v1');
      runRegion(r, 7);
      final before = r.encode();
      expect(SettlementRegion.decode(before).encode(), before);
      finish(r);
      expect(c.people.length, population);
      expect(c.society.population, population);
      expect(c.incidentHistory.last.damage, inInclusiveRange(0, 8));
      expect(c.incidentHistory.last.buildings, [target]);
      return c.incidentHistory.last.damage;
    }

    final unlit = encounter(false), lit = encounter(true);
    expect(unlit, greaterThan(0));
    expect(lit, lessThan(unlit));
  });
  test('Peaceful consent rejects all new destructive encounters and cat visits create no labour or money', () {
    for (final preset in [
      EnvironmentPreset.tundra,
      EnvironmentPreset.caverns,
    ]) {
      final r = biomeTown(preset), c = r.capital.colony;
      for (final kind in [
        IncidentKind.coldSnap,
        IncidentKind.caveObstruction,
        IncidentKind.caveBats,
      ]) {
        expect(c.startIncident(kind, fixture: true), isFalse);
      }
    }
    final r = biomeTown(EnvironmentPreset.deepForest), c = r.capital.colony;
    paint(c, Tool.green, const Cell(3, 16));
    paint(c, Tool.plant, const Cell(4, 18));
    final population = c.people.length, earned = c.visitorEarned;
    expect(c.startIncident(IncidentKind.groveCat, fixture: true), isTrue);
    expect(c.incident!.animal!.bodyId, 'cat-body-v1');
    runRegion(r, 10);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    finish(r);
    expect(c.people.length, population);
    expect(c.visitorEarned, earned);
    expect(c.incidentHistory.last.damage, 0);
    expect(c.incidentHistory.last.kind, 'groveCat');
    expect(c.people.values.every((p) => p.safetyRole == null), isTrue);
  });
  test('readiness mitigation accounts for actual damage and resumes fractional protection exactly', () {
    final r = biomeTown(EnvironmentPreset.tundra), c = r.capital.colony;
    r.setFreeBuild(false);
    choose(r, Discovery.preparedness);
    final id = c.world.at(const Cell(2, 14)).cottageId!;
    var damage = 0;
    for (var i = 0; i < 7; i++) {
      damage += c.damageBuilding(id, 3);
    }
    expect(damage, 16);
    expect(c.status(id)!.health, 84);
    final clone = SettlementRegion.decode(r.encode());
    expect(clone.encode(), r.encode());
    expect(clone.capital.colony.damageBuilding(id, 3), c.damageBuilding(id, 3));
    expect(clone.encode(), r.encode());
    // The fire codec compares real health loss, rather than unmitigated nominal damage.
    c.incidentMode = IncidentMode.standard;
    expect(
      c.startIncident(
        IncidentKind.fire,
        target: c.world.at(const Cell(3, 14)).cottageId,
        fixture: true,
      ),
      isTrue,
    );
    runRegion(r, 15);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });
  test('surface-cavern trade uses real shaft actors, conserves payments and resumes transit exactly', () {
    final r = biomeTown(EnvironmentPreset.plains), surface = r.capital.colony;
    expect(r.found('site-12'), isTrue);
    final cave = r.towns['site-12']!.colony;
    cave.incidentMode = IncidentMode.peaceful;
    paint(cave, Tool.cottage, const Cell(2, 14), const Cell(7, 14));
    paint(cave, Tool.market, const Cell(6, 16));
    paint(cave, Tool.mushroomFarm, const Cell(2, 16));
    paint(cave, Tool.path, const Cell(0, 15), const Cell(0, 12));
    paint(cave, Tool.mineralWorks, const Cell(0, 11));
    expect(r.connectTrade('site-00', 'site-12'), isTrue);
    final originalCash = cash(r), originalMinted = minted(r);
    r.setSpeed(1);
    runUntil(
      r,
      () => r.shipments.values.any((s) => s.state == ShipmentState.loading),
    );
    final ship = r.shipments.values.firstWhere(
      (s) => s.state == ShipmentState.loading,
    );
    final actor = r.towns[ship.origin]!.colony.visits.values.firstWhere(
      (v) => v.freight == ship.id,
    );
    expect(actor.entry, const Cell(1, 15));
    runUntil(r, () => ship.state == ShipmentState.transit);
    expect(actor.actor.cell, const Cell(1, 15));
    final copy = SettlementRegion.decode(r.encode());
    expect(copy.encode(), r.encode());
    runRegion(r, 5);
    runRegion(copy, 5);
    expect(copy.encode(), r.encode());
    paint(surface, Tool.remove, const Cell(1, 15));
    final progress = ship.progress;
    runRegion(r, 5);
    expect(ship.progress, progress);
    expect(surface.session.undo(), isTrue);
    surface.reconcile(surface.session.world);
    runUntil(r, () => r.tradeRoutes.values.first.deliveries > 0);
    expect(cash(r) - originalCash, minted(r) - originalMinted);
    expect(r.towns.values.every((t) => t.colony.clock == r.clock), isTrue);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    final delivered = r.tradeRoutes.values.first.deliveries;
    final reloaded = SettlementRegion.decode(r.encode());
    runRegion(reloaded, .05);
    expect(reloaded.tradeRoutes.values.first.deliveries, delivered);
  });
  test('actual development raises challenge bands while an empty old world stays in establishment', () {
    final empty = biomeTown(EnvironmentPreset.plains);
    runRegion(empty, 500);
    expect(empty.capital.colony.challengeBand, ChallengeBand.establishment);
    final c = scalingTown(85)..incidentMode = IncidentMode.peaceful;
    final r = SettlementRegion.fromColony(c);
    runRegion(r, 400);
    expect(c.workEarned, greaterThan(150000));
    expect(c.challengeBand, ChallengeBand.matureCivilisation);
  });
  test('new Sudo commands remain isolated and fixture offers require real eligible choices', () {
    final normal = biomeTown(EnvironmentPreset.tundra),
        before = normal.encode();
    final debug = SettlementDebugSession(normal);
    debug.command({
      'action': 'discoveryFixture',
      'choices': [
        Discovery.commons.id,
        Discovery.harvest.id,
        Discovery.routes.id,
      ],
    });
    final offer = debug.region.pendingDiscovery!;
    expect(
      SettlementRegion.decode(debug.region.encode()).encode(),
      debug.region.encode(),
    );
    debug.command({
      'action': 'chooseDiscovery',
      'milestone': offer.milestone,
      'id': Discovery.commons.id,
    });
    expect(
      () => debug.command({
        'action': 'chooseDiscovery',
        'milestone': offer.milestone,
        'id': Discovery.harvest.id,
      }),
      throwsFormatException,
    );
    debug.command({'action': 'advanceDay'});
    expect(debug.region.clock, closeTo(normal.clock + 150, 1e-7));
    expect(normal.encode(), before);
    final snapshot = jsonDecode(debug.snapshot());
    expect(
      snapshot['diagnostics']['towns'][0]['society']['population'],
      normal.capital.colony.people.length,
    );
    debug.close();
  });
}
