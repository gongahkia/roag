import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/region.dart';

import 'colony_test.dart' show paint;
import 'goal11_trade_test.dart' show cash, commerceFixture, minted, runUntil;
import 'region_unlock_test.dart' show start;

void main() {
  test(
    'districts and authorities reserve names consistently across reload',
    () {
      final region = start()
        ..variedNames = true
        ..expandedNames = true;
      final sites = region.geography.sites;
      final places = [
        for (final site in sites) ...[
          region.siteName(site),
          region.patronAt(site.id).holding,
        ],
      ];
      final people = [
        for (final site in sites) ...[
          region.patronAt(site.id).name,
          for (final mandate in CivicMandate.values)
            region.civicAuthority(site.id, mandate).name,
        ],
      ];
      expect(places.toSet(), hasLength(places.length));
      expect(people.toSet(), hasLength(people.length));
      final copy = SettlementRegion.decode(region.encode());
      expect(
        sites.map((site) => copy.patronAt(site.id).name),
        sites.map((site) => region.patronAt(site.id).name),
      );
    },
  );

  test('charter surveys and seeded patrons match the site before and after founding', () {
    final region = start()..politicsVersion = 1;
    region.capital.stage = DevelopmentStage.village;
    expect(region.issueLandOffer(), isTrue);
    final sites = region.offeredRegions;
    expect(sites, hasLength(3));
    final names = sites.map((site) => region.patronAt(site.id).style).toSet();
    expect(names, hasLength(3));
    final site = sites.first;
    final terrain = region.charterLandscape(site).toJson();
    final restored = SettlementRegion.decode(region.encode());
    expect(restored.patronAt(site.id).style, region.patronAt(site.id).style);
    expect(restored.unlockRegion(site.id), isTrue);
    expect(restored.towns[site.id]!.colony.world.toJson(), terrain);
    expect(restored.patronBonds[site.id], PatronBond.pledged);
    expect(restored.capital.foundingSpent, SettlementRegion.foundingCost);
    expect(
      SettlementRegion.decode(restored.encode()).encode(),
      restored.encode(),
    );
  });

  test('milestone trade keeps the ledger balanced and a kept charter earns one pact', () {
    final region = commerceFixture(connect: false)..politicsVersion = 1;
    final town = region.towns['site-01']!, colony = town.colony;
    region.patronBonds[town.siteId] = PatronBond.pledged;
    final initialCash = cash(region), initialMint = minted(region);
    expect(region.tradeRoutes, isEmpty);
    runUntil(region, () => region.tradeRoutes.isNotEmpty);
    final route = region.tradeRoutes.values.single;
    expect(route.paid, 0);
    runUntil(region, () => route.deliveries > 0);
    expect(region.pendingPatron, isNull);
    paint(colony, Tool.green, const Cell(4, 16));
    var world = colony.world;
    for (var x = 3; x <= 5; x++) {
      world = world.replace(
        Cell(x, 18),
        const Lot(terrain: Terrain.forest, scenery: Scenery.oak),
      );
    }
    colony.session.world = world;
    colony.reconcile(world);
    expect(region.charterKept(town.siteId), isTrue);
    runUntil(region, () => region.pendingPatron != null, limit: 10);
    expect(cash(region) - initialCash, minted(region) - initialMint);
    final before = region.encode();
    final sponsor = SettlementRegion.decode(before);
    final rival = SettlementRegion.decode(before);
    expect(sponsor.pendingPatron, town.siteId);
    expect(sponsor.choosePatron(town.siteId, PatronBond.sponsor), isTrue);
    expect(rival.choosePatron(town.siteId, PatronBond.rival), isTrue);
    final near = region.geography.neighbours(town.siteId).first;
    const other = RegionalConnection('test', 'site-07', 'site-08', 50, 'road');
    expect(sponsor.patronTravel(near), .8);
    expect(rival.patronTravel(near), .9);
    expect(sponsor.patronTravel(other), 1);
    expect(rival.patronTravel(other), .9);
    expect(sponsor.choosePatron(town.siteId, PatronBond.rival), isFalse);
    expect(sponsor.pendingPatron, isNull);
    expect(
      SettlementRegion.decode(sponsor.encode()).encode(),
      sponsor.encode(),
    );
  });
  test('merchants report an actual brigand interruption on a pass', () {
    final region = commerceFixture()..politicsVersion = 1;
    final geography = region.geography;
    final oldEdge = geography.connections.firstWhere(
      (edge) => edge.contains('site-00') && edge.contains('site-01'),
    );
    region.geography = RegionalGeography(geography.seedText, geography.sites, [
      for (final edge in geography.connections)
        if (edge == oldEdge)
          RegionalConnection(edge.id, edge.a, edge.b, 240, 'pass')
        else
          edge,
    ]);
    runUntil(
      region,
      () => region.shipments.values.any(
        (shipment) => shipment.state == ShipmentState.transit,
      ),
    );
    final shipment = region.shipments.values.firstWhere(
      (s) => s.state == ShipmentState.transit,
    );
    final town = region.towns[shipment.destination]!;
    town.colony.incidentMode = IncidentMode.standard;
    expect(
      town.colony.startIncident(IncidentKind.raiders, fixture: true),
      isTrue,
    );
    runUntil(
      region,
      () => region.history.any((fact) => fact['kind'] == 'merchant-warning'),
      limit: 100,
    );
    expect(shipment.reason, contains('Brigands'));
    final warnings = region.history.where(
      (fact) => fact['kind'] == 'merchant-warning',
    );
    expect(warnings.first['text'], contains('Bandits on the road'));
    region.patronBonds[town.siteId == 'site-00' ? 'site-01' : town.siteId] =
        PatronBond.sponsor;
    expect(
      region.connectionReason(
        region.geography.connections.firstWhere(
          (edge) => edge.id == oldEdge.id,
        ),
      ),
      isNull,
    );
  });
}
