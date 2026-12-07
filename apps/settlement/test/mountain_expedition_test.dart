import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/reasons.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show advance, paint, ordinaryClimate, village;
import 'goal11_trade_test.dart' show runUntil;
import 'working_coasts_test.dart' show buildCoast;

SettlementRegion ridge({bool wide = false}) {
  var w = Landscape.create(202);
  for (var y = 11; y <= 19; y++) {
    for (var x = 1; x <= 17; x++) {
      final rock = x >= 8 && x <= (wide ? 11 : 10);
      w = w.replace(
        Cell(x, y),
        Lot(
          path: y == 15 && x < 8,
          terrain: rock ? Terrain.rock : Terrain.ground,
        ),
      );
    }
  }
  final c = ordinaryClimate(Colony(LandscapeSession(w)))
    ..nextIncidentAt = 1e8
    ..incidentMode = IncidentMode.standard;
  return SettlementRegion.fromColony(c)..enableConnectedCharters();
}

void main() {
  test(
    'a stranded pair rejoins a replacement lane and clears its old warning',
    () {
      final c = village();
      final stranded = c.people.values.toList();
      const lost = Cell(7, 13);
      for (final r in stranded) {
        r
          ..arrived = true
          ..cell = lost
          ..x = lost.x + .5
          ..y = lost.y + .5
          ..message = Reason.homeCut
          ..activity = Activity.waiting;
      }
      expect(c.world.at(lost).path, false);
      expect(lost.neighbours.any(c.world.activePaths.contains), false);
      c.reconcile(c.world);
      expect(stranded.every((r) => r.activity == Activity.settling), true);
      final save = c.encode(), copy = Colony.decode(c.encode());
      expect(copy.encode(), save);
      advance(c, 12);
      advance(copy, 12);
      for (final r in stranded) {
        expect(c.world.activePaths, contains(r.cell));
        expect(r.feedback, isNot(Reason.homeCut));
      }
      expect(copy.encode(), c.encode());
    },
  );

  test(
    'a staffed survey camp opens a finite ridge and preserves its footprint',
    () {
      final r = ridge(), c = r.capital.colony;
      const camp = Cell(7, 14), first = Cell(8, 15), end = Cell(10, 15);
      expect(c.session.preview(Tool.mountainCut, first).valid, false);
      expect(c.session.preview(Tool.path, first).valid, false);
      paint(c, Tool.surveyCamp, camp);
      expect(c.session.preview(Tool.mountainCut, first).valid, false);
      paint(c, Tool.cottage, const Cell(4, 14), const Cell(5, 14));
      r.setSpeed(1);
      runUntil(r, () => c.workers(c.world.at(camp).placeId!) > 0);
      final before = c.session.money;
      c.session.beginStroke(Tool.mountainCut, first);
      final stroke = c.session.stroke!;
      stroke.paintTo(end);
      expect(stroke.changed, hasLength(3));
      expect(c.session.finishStroke(), true);
      c.reconcile(c.session.world);
      r.discoverFromConstruction(stroke);
      expect(c.session.money, before - 15000);
      expect(c.world.activePaths, contains(end));
      expect(c.world.at(end).terrain, Terrain.rock);
      expect(r.frontier.single.expedition, ExpeditionTerrain.mountain);
      expect(r.frontier.single.reportedAt, r.clock);
      expect(r.frontier.single.cell.x, greaterThan(end.x));
      r.discoverFromConstruction(stroke);
      expect(r.frontier, hasLength(1));
      expect(
        r.recordExpedition(
          r.capital,
          end,
          ExpeditionTerrain.mountain,
          guaranteed: true,
        ),
        false,
      );
      expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
      paint(c, Tool.remove, end);
      expect(c.world.at(end).terrain, Terrain.rock);
      expect(c.world.activePaths, isNot(contains(end)));

      final wide = ridge(wide: true).capital.colony..session.unlimited = true;
      expect(wide.session.preview(Tool.mountainCut, first).valid, false);
    },
  );

  test(
    'an avalanche closes the exposed cut while retained stone stays open',
    () {
      final r = ridge(), c = r.capital.colony..session.unlimited = true;
      paint(c, Tool.surveyCamp, const Cell(7, 14));
      paint(c, Tool.market, const Cell(6, 16));
      const first = Cell(8, 15), last = Cell(10, 15);
      paint(c, Tool.mountainCut, first, last);
      paint(c, Tool.retainedPass, const Cell(9, 15));
      expect(
        c.startIncident(
          IncidentKind.avalanche,
          fixture: true,
          target: c.world.at(const Cell(7, 14)).placeId,
        ),
        true,
      );
      advance(c, 8);
      expect(c.world.closures, contains(first));
      expect(c.world.closures, isNot(contains(const Cell(9, 15))));
      expect(Colony.decode(c.encode()).encode(), c.encode());
      advance(c, 54);
      expect(c.world.closures, isEmpty);
      expect(
        c.startIncident(IncidentKind.mountainBandits, fixture: true),
        true,
      );
      expect(c.incident?.animal?.name, 'Mountain bandits');
    },
  );

  test(
    'forest clearing can report a persistent find in the starting landscape',
    () {
      final r = ridge(), c = r.capital.colony..session.unlimited = true;
      var w = c.world;
      for (var x = 1; x < 8; x++) {
        w = w.replace(
          Cell(x, 16),
          const Lot(terrain: Terrain.forest, scenery: Scenery.oak),
        );
      }
      c.session.world = w;
      c.reconcile(w);
      c.session.beginStroke(Tool.clear, const Cell(1, 16));
      final stroke = c.session.stroke!..paintTo(const Cell(7, 16));
      expect(c.session.finishStroke(), true);
      c.reconcile(c.session.world);
      r.discoverFromConstruction(stroke);
      expect(
        r.frontier.any((find) => find.expedition == ExpeditionTerrain.woodland),
        true,
      );
      final saved = r.encode();
      expect(SettlementRegion.decode(saved).encode(), saved);
    },
  );
  test(
    'an encountered community uses real homes and keeps its discovery identity',
    () {
      SettlementRegion? region;
      FrontierFind? discovered;
      for (var x = 1; x < 7 && discovered == null; x++) {
        final settlement = ridge();
        settlement.recordExpedition(
          settlement.capital,
          Cell(x, 15),
          ExpeditionTerrain.woodland,
          guaranteed: true,
        );
        if (settlement.frontier.single.kind == FrontierKind.village) {
          discovered = settlement.frontier.single;
          region = settlement;
        }
      }
      expect(discovered, isNotNull);
      final r = region!, find = discovered!;
      expect(r.exploreFrontier(find), true);
      expect(r.exploreFrontier(find), false);
      expect(find.localVillage!.homes, isNotEmpty);
      expect(
        find.localVillage!.homes.every(r.capital.colony.people.containsKey),
        true,
      );
      final save = r.encode();
      expect(SettlementRegion.decode(save).encode(), save);
    },
  );

  test(
    'a real sea delivery reports coastal finds and preserves their origins',
    () {
      final r = const WorldDraft(
        '5',
        EnvironmentPreset.saltCoast,
        PlayMode.creative,
      ).createRegion()..enableConnectedCharters();
      buildCoast(r.capital.colony);
      expect(r.chartHarbour(r.capital.siteId), true);
      expect(r.found(RegionalCommerce.offshoreSite), true);
      final island = r.towns[RegionalCommerce.offshoreSite]!;
      buildCoast(island.colony, fishing: false);
      expect(r.connectTrade(r.capital.siteId, island.siteId), true);
      r.setSpeed(1);
      runUntil(
        r,
        () => r.shipments.values.any(
          (shipment) =>
              shipment.maritime && shipment.state == ShipmentState.delivered,
        ),
      );
      expect(
        r.frontier
            .where((find) => find.expedition == ExpeditionTerrain.coast)
            .map((find) => find.site),
        containsAll([r.capital.siteId, island.siteId]),
      );
      final save = r.encode();
      expect(SettlementRegion.decode(save).encode(), save);
    },
  );
}
