import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/construction_catalogue.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/construction_progression.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/room_layout.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/technology.dart';
import 'package:roag_settlement/technology_graph_layout.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show advance, paint;
import 'regional_hazards_test.dart' show exposedTown, farm;
import 'ferry_fixture.dart';
import 'goal09_incident_test.dart' show until;

void learn(SettlementRegion region, Technology node) {
  if (region.hasTechnology(node)) return;
  for (final required in node.requires) {
    learn(region, required);
  }
  expect(region.researchTechnology(node), isTrue, reason: node.label);
}

SettlementRegion start({bool paid = true, PlayMode mode = PlayMode.survival}) =>
    WorldDraft(
      '202',
      EnvironmentPreset.plains,
      mode,
    ).createRegion(paidTechnology: paid);

void main() {
  test('the radial chart keeps every node in a distinct branch and card', () {
    final layout = TechnologyGraphLayout();
    expect(layout.size.width, lessThan(1800));
    expect(layout.size.height, lessThan(1720));
    expect(layout.rects.keys, unorderedEquals(Technology.values));
    expect(layout.rects[Technology.founding]!.center, layout.hub);
    final rootDirections = layout.roots.values.toSet().map(
      (root) => layout.rects[root]!.center - layout.hub,
    );
    expect(rootDirections.length, 5);
    for (final direction in [
      const Offset(0, -1),
      const Offset(0, 1),
      const Offset(-1, 0),
      const Offset(1, 0),
    ]) {
      expect(
        rootDirections.any(
          (root) => root.dx * direction.dx + root.dy * direction.dy > 100,
        ),
        isTrue,
      );
    }
    for (final node in Technology.values) {
      final card = layout.rects[node]!;
      expect(
        layout.rects.entries.any(
          (entry) => entry.key != node && entry.value.overlaps(card),
        ),
        isFalse,
        reason: node.label,
      );
      for (final prerequisite in node.requires) {
        expect(
          (layout.rects[prerequisite]!.center - layout.hub).distance,
          lessThan((card.center - layout.hub).distance),
          reason: node.label,
        );
      }
    }
  });
  test('researched signets give one saved local effect and can change the next day', () {
    final region = start();
    final town = region.active;
    town.stage = DevelopmentStage.town;
    town.colony.session.money = 2000000;
    expect(region.displaySignet(Technology.guestSignet), isFalse);
    for (final node in [
      Technology.homesteads,
      Technology.commons,
      Technology.hospitality,
      Technology.publicTables,
      Technology.festivalCharter,
      Technology.guestSignet,
      Technology.roads,
      Technology.watch,
      Technology.fortification,
      Technology.civilDefence,
      Technology.frontierLifelines,
      Technology.wardBadge,
    ]) {
      expect(region.researchTechnology(node), isTrue, reason: node.label);
    }
    expect(town.colony.visitorInterval!(), closeTo(.81, 1e-9));
    expect(region.displaySignet(Technology.guestSignet), isTrue);
    expect(region.displaySignet(Technology.wardBadge), isFalse);
    expect(town.colony.visitorInterval!(), closeTo(.81 * .85, 1e-9));
    expect(town.colony.damageMultiplier!(), closeTo(.81, 1e-9));
    final saved = region.encode();
    final copy = SettlementRegion.decode(saved);
    expect(copy.encode(), saved);
    expect(copy.active.signet, Technology.guestSignet);
    expect(copy.displaySignet(Technology.wardBadge), isFalse);
    copy.active.colony.clock += Rules.day;
    expect(copy.displaySignet(Technology.wardBadge), isTrue);
    expect(copy.active.colony.damageMultiplier!(), closeTo(.81 * .85, 1e-9));
    expect(copy.active.colony.visitorInterval!(), closeTo(.81, 1e-9));
    final bad = jsonDecode(saved);
    bad['towns'][0]['signet'] = [Technology.groveCharm.id, 1];
    expect(
      () => SettlementRegion.decode(jsonEncode(bad)),
      throwsFormatException,
    );
  });

  test('research charges once, enables normal construction and persists', () {
    final region = start();
    final session = region.active.colony.session;
    final road = region.active.colony.world.arrival.neighbours.firstWhere(
      (cell) => session.world.contains(cell) && session.world.at(cell).path,
    );
    expect(region.constructionVersion, 4);
    expect(
      ConstructionCatalogue.ranked(region, {}).toSet(),
      ConstructionProgression.foundation,
    );
    expect(session.preview(Tool.stoneRoad, road).valid, isFalse);
    final before = session.money;
    expect(region.researchTechnology(Technology.roads), isTrue);
    expect(region.researchTechnology(Technology.roads), isFalse);
    expect(session.money, before - Technology.roads.cost);
    expect(ConstructionCatalogue.ranked(region, {}), contains(Tool.stoneRoad));
    expect(session.commit(session.preview(Tool.stoneRoad, road)), isTrue);
    expect(
      region.history.where((fact) => fact['kind'] == 'technology-learned'),
      hasLength(1),
    );
    final encoded = region.encode();
    final restored = SettlementRegion.decode(encoded);
    expect(restored.encode(), encoded);
    expect(restored.hasTechnology(Technology.roads), isTrue);
    expect(restored.hasTechnology(Technology.husbandry), isFalse);
    expect(restored.toolAvailable(Tool.stoneRoad), isTrue);
    expect(restored.active.colony.session.money, session.money);
  });

  test(
    'paired prerequisites, Village and exact balance gate an advanced node',
    () {
      final region = start();
      final session = region.active.colony.session;
      const node = Technology.coastalTrade;
      expect(region.researchTechnology(node), isFalse);
      expect(region.researchTechnology(Technology.roads), isTrue);
      expect(region.researchTechnology(Technology.waterways), isTrue);
      expect(region.technologyIssue(node), contains('Guild Crafts'));
      expect(region.researchTechnology(Technology.craft), isTrue);
      expect(region.researchTechnology(Technology.guilds), isTrue);
      expect(region.technologyIssue(node), 'Requires a Village.');
      region.capital.stage = DevelopmentStage.village;
      session.money = node.cost - 1;
      expect(region.technologyIssue(node), contains('treasury'));
      expect(region.researchTechnology(node), isFalse);
      expect(session.money, node.cost - 1);
      session.money++;
      expect(region.researchTechnology(node), isTrue);
      expect(session.money, 0);
      expect(region.toolAvailable(Tool.cargoWharf), isTrue);
      expect(region.toolAvailable(Tool.forge), isFalse);
    },
  );

  test(
    'construction tools are researched while seasonal boons remain separate',
    () {
      final region = start();
      final colony = region.active.colony;
      region.capital.stage = DevelopmentStage.village;
      region.discoveries.addAll([Discovery.craft, Discovery.harvest]);
      expect(region.toolAvailable(Tool.stoneRoad), isFalse);
      expect(region.toolAvailable(Tool.forge), isFalse);
      expect(region.toolAvailable(Tool.pasture), isFalse);
      expect(region.constructionUnlocks(Discovery.harvest), isEmpty);
      expect(colony.productionBonus!(Place.garden), closeTo(1.15, 1e-9));
      expect(region.researchTechnology(Technology.husbandry), isTrue);
      expect(colony.productionBonus!(Place.garden), closeTo(1.25, 1e-9));
      expect(region.toolAvailable(Tool.pasture), isTrue);
      expect(region.toolAvailable(Tool.forge), isFalse);
      expect(region.constructionUnlocks(Discovery.causeway), isEmpty);
      expect(
        Technology.byTool.keys.toSet(),
        containsAll({
          ...ConstructionProgression.foundation,
          ...ConstructionProgression.villageTrades,
          ...ConstructionProgression.sources.keys,
        }),
      );
    },
  );

  test('legacy tools are retained and Creative research costs nothing', () {
    final legacy = start(paid: false);
    final initial = Tool.values.where(legacy.toolAvailable).toSet();
    expect(legacy.technologyPrice(Technology.homesteads), 0);
    expect(legacy.researchTechnology(Technology.homesteads), isTrue);
    expect(legacy.researchTechnology(Technology.husbandry), isTrue);
    expect(
      Tool.values.where(legacy.toolAvailable).toSet(),
      containsAll(initial),
    );
    expect(
      legacy.active.colony.productionBonus!(Place.garden),
      closeTo(1.10, 1e-9),
    );
    expect(
      SettlementRegion.decode(legacy.encode())
          .hasTechnology(Technology.husbandry),
      isTrue,
    );

    final creative = start(mode: PlayMode.creative);
    final money = creative.active.colony.session.money;
    expect(
      ConstructionCatalogue.ranked(creative, {}).toSet(),
      ConstructionProgression.foundation,
    );
    final session = creative.active.colony.session;
    final road = session.world.arrival.neighbours.firstWhere(
      (cell) => session.world.contains(cell) && session.world.at(cell).path,
    );
    // Both the free preview and a forged pre-lock placement use the same check.
    expect(session.preview(Tool.stoneRoad, road).valid, isFalse);
    expect(
      session.commit(evaluate(session.world, Tool.stoneRoad, road)),
      isFalse,
    );
    session.beginStroke(Tool.stoneRoad, road);
    expect(session.finishStroke(), isFalse);
    expect(creative.researchTechnology(Technology.roads), isTrue);
    expect(session.commit(session.preview(Tool.stoneRoad, road)), isTrue);
    expect(session.money, money);
  });

  test('malformed or prerequisite-free research histories are rejected', () {
    final encoded = start().encode();
    for (final bad in [
      null,
      'technology',
      [Technology.founding.id],
      [Technology.roads.id, Technology.roads.id],
      [Technology.coastalTrade.id],
      ['unknown-v1'],
    ]) {
      final data = jsonDecode(encoded) as Map<String, dynamic>;
      data['technologies'] = bad;
      expect(
        () => SettlementRegion.decode(jsonEncode(data)),
        throwsFormatException,
      );
    }
  });

  test(
    'late research adds effects once and opens commission plans across saves',
    () {
      final region = start();
      final town = region.capital;
      final colony = town.colony;
      colony.session.money = 1000000;
      town.stage = DevelopmentStage.village;
      paint(colony, Tool.cottage, const Cell(2, 14));
      final owner = colony.world.cottages.keys.single;
      const plan = 'research-serving-board';
      expect(town.rooms.commission(colony.world, owner, plan), isFalse);
      expect(RoomArt.byId.keys, containsAll(Technology.byFurnishing.keys));
      expect(
        Technology.values.map((node) => (node.column, node.row)).toSet(),
        hasLength(Technology.values.length),
      );
      for (final node in [
        Technology.homesteads,
        Technology.commons,
        Technology.hospitality,
        Technology.publicTables,
        Technology.husbandry,
        Technology.waterworks,
        Technology.irrigation,
        Technology.grainReserves,
      ]) {
        expect(region.researchTechnology(node), isTrue, reason: node.label);
      }
      expect(town.rooms.commission(colony.world, owner, plan), isTrue);
      expect(colony.productionBonus!(Place.garden), closeTo(1.20, 1e-9));
      expect(
        colony.productionBonus!(Place.communityKitchen),
        closeTo(1.10, 1e-9),
      );
      expect(
        region.technologyIssue(Technology.festivalCharter),
        'Requires a Town.',
      );
      town.stage = DevelopmentStage.town;
      expect(region.researchTechnology(Technology.festivalCharter), isTrue);
      expect(colony.visitorInterval!(), closeTo(.81, 1e-9));
      final encoded = region.encode();
      final restored = SettlementRegion.decode(encoded);
      expect(restored.encode(), encoded);
      expect(restored.hasTechnology(Technology.festivalCharter), isTrue);
      expect(restored.capital.rooms.pending?.kind, plan);
      expect(
        restored.capital.colony.productionBonus!(Place.garden),
        closeTo(1.20, 1e-9),
      );
      expect(restored.capital.colony.visitorInterval!(), closeTo(.81, 1e-9));
      expect(restored.researchTechnology(Technology.grainReserves), isFalse);
    },
  );

  test('older browser saves keep buildings while only researched tools remain visible', () {
    final old = start(paid: false);
    final colony = old.active.colony;
    paint(colony, Tool.chimneyCottage, const Cell(2, 14));
    expect(old.researchTechnology(Technology.roads), isTrue);
    final built = colony.world.cottages.keys.single;
    final region = SettlementRegion.decode(old.encode())
      ..enableResearchConstruction();
    expect(region.active.colony.world.cottages, contains(built));
    expect(region.toolAvailable(Tool.stoneRoad), isTrue);
    expect(region.toolAvailable(Tool.chimneyCottage), isFalse);
    expect(
      ConstructionCatalogue.ranked(region, {'chimneyCottage': 100}),
      isNot(contains(Tool.chimneyCottage)),
    );
    expect(region.researchTechnology(Technology.homesteads), isTrue);
    expect(region.toolAvailable(Tool.chimneyCottage), isTrue);
    expect(SettlementRegion.decode(region.encode()).encode(), region.encode());
  });

  test('specialist letters fund research without opening construction', () {
    final region = start();
    region.capital.stage = DevelopmentStage.village;
    final tools = [
      Tool.causeway,
      Tool.mineralWorks,
      Tool.mineDepot,
      Tool.mineTrack,
    ];
    region.discoveries.addAll([Discovery.mineralWorks, Discovery.causeway]);
    expect(tools.any(region.toolAvailable), isFalse);
    expect(region.constructionUnlocks(Discovery.mineralWorks), isEmpty);
    expect(region.technologyPrice(Technology.mineralSurvey), 40000);
    expect(region.technologyPrice(Technology.raisedCrossings), 35000);
    for (final node in [
      Technology.roads,
      Technology.waterways,
      Technology.raisedCrossings,
      Technology.craft,
      Technology.metals,
      Technology.mineralSurvey,
    ]) {
      expect(region.researchTechnology(node), isTrue, reason: node.label);
    }
    expect(tools.every(region.toolAvailable), isTrue);
    expect(region.discoveries, {Discovery.mineralWorks, Discovery.causeway});
  });

  test(
    'each radial tool belongs to a technology, with a viable cavern foundation',
    () {
      expect(Technology.byTool.keys.toSet(), Tool.values.toSet());
      final region = const WorldDraft(
        '202',
        EnvironmentPreset.caverns,
        PlayMode.survival,
      ).createRegion(paidTechnology: true);
      expect(ConstructionCatalogue.ranked(region, {}).toSet(), {
        ...ConstructionProgression.foundation,
        ...ConstructionProgression.cavernFoundation,
      });
      expect(
        region.technologyTools(Technology.founding),
        contains(Tool.mushroomFarm),
      );
      expect(region.hasTechnology(Technology.cavernGardens), isFalse);
    },
  );

  test('district plans unlock real construction and a supplied Field Clinic treats an outbreak', () {
    final colony = exposedTown(EnvironmentPreset.plains);
    final region = SettlementRegion.fromColony(colony)
      ..enableResearchConstruction();
    region.active.stage = DevelopmentStage.town;
    colony.session.money = 2000000;
    final target = colony.world.cottages.entries.first;
    final clinic = colony.world.cells.firstWhere(
      (cell) =>
          (cell.x - target.value.x).abs() + (cell.y - target.value.y).abs() <=
              11 &&
          evaluate(colony.world, Tool.fieldClinic, cell).valid,
    );
    expect(colony.session.preview(Tool.fieldClinic, clinic).valid, isFalse);
    expect(region.toolAvailable(Tool.councilHouse), isFalse);
    learn(region, Technology.districtClinics);
    learn(region, Technology.councilCharter);
    until(colony, () => colony.people[target.key]?.arrived == true);
    expect(
      colony.startIncident(
        IncidentKind.outbreak,
        target: target.key,
        fixture: true,
      ),
      isTrue,
    );
    paint(colony, Tool.fieldClinic, clinic);
    final council = colony.world.cells.firstWhere(
      (cell) => colony.session.preview(Tool.councilHouse, cell).valid,
    );
    paint(colony, Tool.councilHouse, council);
    expect(colony.places(Place.councilHouse).single.value, council);
    expect(colony.socialCapacity(colony.world.at(council).placeId), 6);
    final id = colony.world.at(clinic).placeId!;
    final access = colony.placeAccess(id)!;
    final town = region.active;
    final worker = colony.people.values.first;
    worker
      ..workId = id
      ..destination = id
      ..activity = Activity.working
      ..cell = access
      ..x = access.x + .5
      ..y = access.y + .5
      ..workProgress = 0
      ..route.clear();
    final goods = town.produced[TradeGood.provisions]!;
    town.produced[TradeGood.provisions] = goods + 1;
    town.industry.batches[id] = IndustryBatch(Place.fieldClinic)
      ..consumed = 1
      ..completed = 1
      ..portions = 1;
    advance(colony, 8);
    expect(colony.incidentHistory.last.outcome, 'care reached the households');
    expect(town.industry.batches[id]!.portions, 0);
    expect(town.industry.batches[id]!.served, 1);
    final saved = region.encode();
    expect(SettlementRegion.decode(saved).encode(), saved);
  });

  test('a Flood Survey mitigates flood damage and the Ledger speeds freight locally', () {
    final c = exposedTown(EnvironmentPreset.river, feature: Terrain.water);
    final region = SettlementRegion.fromColony(c)..enableResearchConstruction();
    region.active.stage = DevelopmentStage.town;
    c.session.money = 2000000;
    final target = c.world.at(farm).placeId!;
    final cell = c.buildingCell(target)!;
    expect(
      c.startIncident(IncidentKind.riverFlood, target: target, fixture: true),
      isTrue,
    );
    final base = c.floodDamageMultiplier!(cell);
    learn(region, Technology.floodSurvey);
    expect(c.floodDamageMultiplier!(cell), .8 * base);
    expect(
      c.damageBuilding(target, 10),
      7,
    ); // the required Town Watch also applies.
    learn(region, Technology.merchantLedger);
    final original = c.freightServiceRate(target);
    expect(region.displaySignet(Technology.merchantLedger), isTrue);
    expect(c.freightServiceRate(target), closeTo(original * 1.2, 1e-9));
    final saved = region.encode();
    expect(SettlementRegion.decode(saved).encode(), saved);
  });

  test(
    'the Ferry Writ reserves priority for one work journey on real boarding',
    () {
      final region = ferryTown(PlayMode.creative, houses: false);
      final colony = region.active.colony;
      paint(colony, Tool.cottage, const Cell(1, 14), const Cell(4, 14));
      region.enableResearchConstruction();
      learn(region, Technology.ferryWrit);
      expect(region.displaySignet(Technology.ferryWrit), isTrue);
      final ferry = colony.ferries.single;
      colony.speed = 1;
      colony.climate = Climate(
        colony.world.seed,
        fixedWeather: WeatherKind.clear,
      );
      until(colony, () => colony.ferryStaffed(ferry));
      final crew = colony.people.values.firstWhere(
        (r) =>
            r.activity == Activity.working &&
            (r.workId == ferry.a || r.workId == ferry.b),
      );
      final people = colony.people.values.where((r) => r != crew).toList()
        ..sort((a, b) => a.homeId.compareTo(b.homeId));
      final from = ferry.fromRoad, to = ferry.toRoad;
      for (final passenger in people) {
        passenger
          ..arrived = true
          ..cell = from
          ..x = from.x + .5
          ..y = from.y + .5
          ..activity = Activity.socialTravel
          ..route.clear()
          ..route.add(to);
      }
      final commuter = people.last..activity = Activity.workTravel;
      expect(colony.ferryQueue(ferry), hasLength(3));
      colony.updateFerries(Rules.ferryBoarding);
      expect(ferry.passengers, [commuter.homeId, people.first.homeId]);
    },
  );

  test(
    'winter research and household apprentices affect their intended output',
    () {
      final r = start(mode: PlayMode.creative);
      final c = r.active.colony;
      paint(c, Tool.cottage, const Cell(2, 14));
      final house = c.people.keys.single;
      c.households.homes[house] = Household()
        ..members.add(const FamilyMember('Lark Reed', 'child', -6, 48));
      c.climate = Climate(
        c.world.seed,
        calendar: const Calendar(initialSeason: Season.winter),
      );
      expect(c.householdOutput(house, workplace: Place.workshop), 1.08);
      learn(r, Technology.apprenticeships);
      learn(r, Technology.winterPantries);
      expect(c.householdOutput(house, workplace: Place.workshop), 1.16);
      expect(c.householdOutput(house, workplace: Place.garden), 1.08);
      expect(c.productionBonus!(Place.fieldClinic), 1.15);
      expect(c.productionBonus!(Place.market), 1);
    },
  );
}
