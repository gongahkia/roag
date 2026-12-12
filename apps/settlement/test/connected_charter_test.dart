import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/technology.dart';

import 'colony_test.dart' show paint;
import 'goal11_trade_test.dart' show runUntil;
import 'region_unlock_test.dart' show start;

void main() {
  test('a river charter expands the same town and preserves its residents and edits', () {
    final region = start()..politicsVersion = 1;
    region.enableConnectedCharters();
    final capital = region.capital;
    final colony = capital.colony;
    paint(colony, Tool.cottage, const Cell(2, 14));
    final resident = colony.people.values.single;
    final before = colony.world, cash = colony.session.money;
    capital.stage = DevelopmentStage.village;
    expect(region.issueLandOffer(), isTrue);
    expect(region.offeredRegions.map((s) => s.id), contains('site-02'));
    expect(region.unlockRegion('site-02'), isTrue);
    expect(region.towns.length, 1);
    expect(region.activeId, capital.siteId);
    expect(colony.session.money, cash - SettlementRegion.connectedCharterFee);
    expect(colony.people[resident.homeId], same(resident));

    final parcel = region.districtParcel('site-02')!;
    expect(parcel.biome, EnvironmentPreset.river);
    expect(
      colony.world.cells.any(
        (c) =>
            parcel.contains(c.x, c.y) &&
            colony.world.at(c).terrain == Terrain.water,
      ),
      isTrue,
    );
    expect(colony.world.parcels.length, before.parcels.length + 1);
    expect(
      colony.world.cells.length,
      before.cells.length + parcel.width * parcel.height,
    );

    final copy = SettlementRegion.decode(region.encode());
    expect(copy.encode(), region.encode());
    expect(copy.charterFocus('site-02'), region.charterFocus('site-02'));
    final compact = region.encode(compactTerrain: true);
    expect(SettlementRegion.decode(compact).encode(), region.encode());
    final malformed = jsonDecode(compact) as Map<String, dynamic>;
    final table =
        malformed['towns'][0]['colony']['lots'][r'$tiles'] as List<dynamic>;
    final indices = base64Decode(table[1] as String);
    indices[0] = indices[1] = 255;
    table[1] = base64Encode(indices);
    expect(
      () => SettlementRegion.decode(jsonEncode(malformed)),
      throwsFormatException,
    );
    expect(colony.session.undo(), isTrue);
    expect(colony.session.world.parcels.length, 1);
    expect(
      colony.session.world.cottages.keys,
      isNot(contains(resident.homeId)),
    );
    expect(colony.session.redo(), isTrue);
    expect(colony.session.world.cottages.keys, contains(resident.homeId));
  });

  test('unclaimed charters expire without charging or expanding land', () {
    final region = start()..politicsVersion = 1;
    region.enableConnectedCharters();
    region.capital.stage = DevelopmentStage.village;
    expect(region.issueLandOffer(), isTrue);
    final money = region.treasury;
    region.capital.colony.clock += 3 * Rules.day;
    expect(region.unlockRegion('site-01'), isFalse);
    expect(region.issueLandOffer(), isTrue);
    expect(region.hasLandOffer, isFalse);
    expect(region.issueLandOffer(), isFalse);
    expect(region.treasury, money);
    expect(region.capital.colony.world.parcels, isEmpty);
    expect(region.history.last['text'], contains('withdrew'));
  });

  test('a woodland patron rewards working the chartered district', () {
    final region = start()..politicsVersion = 1;
    region.enableConnectedCharters();
    region.capital.stage = DevelopmentStage.village;
    expect(region.issueLandOffer(), isTrue);
    const id = 'site-01';
    expect(region.unlockRegion(id), isTrue);
    final colony = region.capital.colony;
    final parcel = region.districtParcel(id)!;
    expect(parcel.direction, LandDirection.north);
    const x = 4;
    final y = colony.world.arrival.y;
    var world = colony.world;
    for (var row = y - 1; row >= parcel.bottom - 6; row--) {
      if (!world.at(Cell(x, row)).path) {
        world = world.replace(Cell(x, row), const Lot());
      }
    }
    for (var row = parcel.bottom - 1; row >= parcel.bottom - 6; row--) {
      world = world.replace(Cell(x + 1, row), const Lot());
      world = world.replace(
        Cell(x + 2, row),
        const Lot(terrain: Terrain.forest, scenery: Scenery.oak),
      );
    }
    colony.session.world = world;
    colony.reconcile(world);
    paint(colony, Tool.path, Cell(x, y), const Cell(x, -6));
    paint(colony, Tool.green, const Cell(x + 1, -1));
    expect(region.charterKept(id), isTrue);
    runUntil(region, () => region.pendingPatron == id, limit: 10);
    expect(region.choosePatron(id, PatronBond.sponsor), isTrue);
    expect(
      region.hasPatronEscort(
        const RegionalConnection('road', 'site-00', 'site-02', 50, 'road'),
      ),
      isTrue,
    );
    expect(region.toolAvailable(Tool.lumberCamp), isTrue);
    expect(region.districtCommission(id), isNot(contains('Woodland Care')));
    final current = SettlementRegion.decode(region.encode())
      ..enableResearchConstruction();
    expect(current.toolAvailable(Tool.lumberCamp), isFalse);
    expect(current.districtCommission(id), contains('Woodland Care'));
    expect(current.researchTechnology(Technology.husbandry), isTrue);
    expect(current.researchTechnology(Technology.woodland), isTrue);
    expect(current.toolAvailable(Tool.lumberCamp), isTrue);
    expect(current.districtCommission(id), isNot(contains('Woodland Care')));
    expect(region.charterOutput('site-00', Place.lumberCamp), 0);
    paint(colony, Tool.cottage, const Cell(x + 1, -2), const Cell(x + 1, -3));
    paint(colony, Tool.lumberCamp, const Cell(x + 1, -4));
    runUntil(region, () => region.charterCommissions.contains(id));
    expect(region.charterOutput('site-00', Place.lumberCamp), .1);
    expect(region.charterOutput('site-00', Place.garden), 0);
    expect(SettlementRegion.decode(region.encode()).charterCommissions, {id});
  });
}
