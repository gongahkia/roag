import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/resident_identity.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/town_life_dialog.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show advance, paint;
import 'regional_hazards_test.dart' show exposedTown, farm, approach;
import 'goal09_incident_test.dart' show until;

void main() {
  test('reserving a repeated name preserves its surname and determinism', () {
    const original = 'Briar Bough';
    final left = {original}, right = {original};
    final names = [
      for (var i = 0; i < 5; i++)
        ResidentIdentity.reserveName('home-$i', original, left),
    ];
    expect(names.toSet(), hasLength(5));
    expect(names.every((name) => name.endsWith(' Bough')), isTrue);
    expect(names, [
      for (var i = 0; i < 5; i++)
        ResidentIdentity.reserveName('home-$i', original, right),
    ]);
  });

  for (final (kind, biome, nearby) in [
    (IncidentKind.hailstorm, EnvironmentPreset.plains, null),
    (IncidentKind.earthquake, EnvironmentPreset.highlands, Terrain.rock),
    (IncidentKind.eruption, EnvironmentPreset.emberlands, Terrain.rock),
    (IncidentKind.typhoon, EnvironmentPreset.saltCoast, Terrain.water),
    (IncidentKind.forestFire, EnvironmentPreset.woodlands, Terrain.forest),
  ]) {
    test(
      '${kind.name} uses local conditions and round-trips while active and after recovery',
      () {
        final c = exposedTown(biome, feature: nearby)
          ..households.enabled = true;
        final target = c.world.at(farm).placeId!;
        expect(c.startIncident(kind, target: target, fixture: true), isTrue);
        advance(c, 8);
        expect(c.incident?.state, isNot('warning'));
        if (kind == IncidentKind.hailstorm) {
          expect(c.harvestIncidentMultiplier(target), .6);
        } else if (kind == IncidentKind.forestFire) {
          expect(c.burning(target), isTrue);
        } else {
          expect(c.world.closures, contains(approach));
        }
        final checkpoint = c.encode();
        final restored = Colony.decode(checkpoint);
        expect(restored.encode(), checkpoint);
        advance(c, 50);
        advance(restored, 50);
        expect(restored.encode(), c.encode());
        expect(c.incidentHistory.single.kind, kind.name);
        expect(c.world.closures, isEmpty);
        expect(Colony.decode(c.encode()).encode(), c.encode());
      },
    );
  }

  test('a connected household can welcome a child, mourn a loss and retain its names', () {
    final c = exposedTown(EnvironmentPreset.plains);
    final region = SettlementRegion.fromColony(c)..enableHouseholdLife();
    advance(c, Rules.day + .1);
    final person = c.people.values.first;
    final home = c.households.homes[person.homeId]!;
    home.members
      ..clear()
      ..add(FamilyMember('Aster Reed', 'partner', c.day - 18, 58));
    home.nextBirth = 3;
    c.society
      ..satisfaction = 78
      ..nextAt = 2 * Rules.day + 1;
    advance(c, 2 * Rules.day - c.clock + .1);
    expect(home.members.where((m) => m.role == 'child'), hasLength(1));
    expect(
      townNews(
        region,
        region.active,
      ).any((e) => e.text.contains('was born') && e.tone == NewsTone.good),
      isTrue,
    );
    final before = c.householdPopulation;
    expect(
      c.startIncident(
        IncidentKind.outbreak,
        target: person.homeId,
        fixture: true,
      ),
      isTrue,
    );
    advance(c, 10);
    expect(c.districtOutput(person), .55);
    final saved = region.encode();
    final restored = SettlementRegion.decode(saved);
    expect(restored.encode(), saved);
    advance(c, 45);
    advance(restored.active.colony, 45);
    expect(restored.encode(), region.encode());
    expect(c.householdPopulation, before - 1);
    expect(c.householdOutput(person.homeId), .65);
    expect(c.people[person.homeId]!.name, person.name);
    expect(
      townNews(region, region.active).any(
        (e) =>
            e.text.startsWith('Aster Reed died') && e.tone == NewsTone.warning,
      ),
      isTrue,
    );
  });

  test('a staffed and supplied Apothecary contains household illness', () {
    final c = exposedTown(EnvironmentPreset.plains);
    const home = Cell(7, 16);
    final clinic = c.world.cells.firstWhere(
      (cell) =>
          (cell.x - home.x).abs() + (cell.y - home.y).abs() <= 7 &&
          c.session.preview(Tool.apothecary, cell).valid,
    );
    paint(c, Tool.apothecary, clinic);
    advance(c, 45);
    final target = c.world.at(const Cell(7, 16)).cottageId!;
    final apothecary = c.world.at(clinic).placeId!;
    c.industryAvailable = (_, _) => true;
    c.servicePortions = (_) => 0;
    expect(
      c.startIncident(IncidentKind.outbreak, target: target, fixture: true),
      isTrue,
    );
    final worker = c.people.values.first;
    final access = c.placeAccess(apothecary)!;
    worker
      ..workId = apothecary
      ..destination = apothecary
      ..activity = Activity.working
      ..cell = access
      ..x = access.x + .5
      ..y = access.y + .5
      ..workProgress = 0
      ..route.clear();
    c.servicePortions = (_) => 1;
    advance(c, 8);
    expect(c.incident, isNull);
    expect(c.incidentHistory.last.outcome, 'care reached the households');
    expect(Colony.decode(c.encode()).encode(), c.encode());
  });

  test(
    'an active strike stops actual workplace earnings and survives reload',
    () {
      final c = exposedTown(EnvironmentPreset.plains);
      paint(c, Tool.remove, farm);
      paint(c, Tool.workshop, farm);
      final workplace = c.world.at(farm).placeId!;
      until(c, () => c.workers(workplace) > 0);
      expect(c.startIncident(IncidentKind.strike, fixture: true), isTrue);
      advance(c, 8);
      final earned = c.workEarned;
      expect(c.incident?.state, 'disrupted');
      advance(c, 10);
      expect(c.workEarned, earned);
      final copy = Colony.decode(c.encode());
      advance(c, 50);
      advance(copy, 50);
      expect(copy.encode(), c.encode());
      expect(c.incidentHistory.last.kind, 'strike');
      expect(c.workEarned, greaterThan(earned));
    },
  );

  test(
    'street unrest closes vulnerable roads while protected routes remain open',
    () {
      final c = exposedTown(EnvironmentPreset.plains);
      paint(c, Tool.market, const Cell(8, 14));
      paint(c, Tool.stoneRoad, const Cell(8, 15));
      expect(c.startIncident(IncidentKind.riot, fixture: true), isTrue);
      advance(c, 8);
      expect(c.world.closures, isNot(contains(const Cell(8, 15))));
      final checkpoint = c.encode();
      expect(Colony.decode(checkpoint).encode(), checkpoint);
      advance(c, 48);
      expect(c.incidentHistory.last.kind, 'riot');
      expect(c.incident, isNull);
    },
  );

  test(
    'border raiders follow a real road and their losses reconcile on replay',
    () {
      final c = exposedTown(EnvironmentPreset.highlands, feature: Terrain.rock);
      paint(c, Tool.market, const Cell(8, 14));
      expect(c.startIncident(IncidentKind.borderRaid, fixture: true), isTrue);
      expect(c.incident?.animal?.name, 'Border raiders');
      advance(c, 12);
      final copy = Colony.decode(c.encode());
      advance(c, 120);
      advance(copy, 120);
      expect(copy.encode(), c.encode());
      expect(c.incidentHistory.last.kind, 'borderRaid');
      expect(c.incidentSpent, 4000);
    },
  );

  test('a depleted Lumber Camp recovers when nearby timber is replanted', () {
    final c = exposedTown(EnvironmentPreset.woodlands, feature: Terrain.forest);
    const camp = Cell(8, 14);
    final timber = const [Cell(8, 13), Cell(9, 13), Cell(10, 13)];
    var world = c.world;
    for (final cell in const [
      Cell(5, 13),
      Cell(7, 13),
      Cell(5, 12),
      Cell(6, 12),
      Cell(7, 12),
    ]) {
      world = world.replace(cell, const Lot());
    }
    world = world.replace(
      timber.first,
      const Lot(terrain: Terrain.forest, scenery: Scenery.oak),
    );
    c.session.world = world;
    c.reconcile(world);
    paint(c, Tool.lumberCamp, camp);
    expect(
      c.startIncident(IncidentKind.woodlandDecline, fixture: true),
      isTrue,
    );
    advance(c, 8);
    expect(c.incident?.state, 'disrupted');
    expect(Colony.decode(c.encode()).encode(), c.encode());
    for (final cell in timber.skip(1)) {
      paint(
        c,
        Tool.shadeGrove,
        cell == timber[1] ? const Cell(9, 14) : const Cell(9, 16),
      );
    }
    advance(c, 2);
    expect(
      c.incidentHistory.last.outcome,
      'new planting restored the timber stand',
    );
  });

  test(
    'violent crime slows nearby households and leaves other workers alone',
    () {
      final c = exposedTown(EnvironmentPreset.plains);
      advance(c, 45);
      final home = c.world.at(const Cell(2, 16)).cottageId!;
      expect(
        c.startIncident(IncidentKind.violentCrime, target: home, fixture: true),
        isTrue,
      );
      advance(c, 8);
      expect(c.districtOutput(c.people[home]!), .75);
      final acrossTown = c.world.at(const Cell(7, 16)).cottageId!;
      expect(c.districtOutput(c.people[acrossTown]!), 1);
      final checkpoint = c.encode();
      expect(Colony.decode(checkpoint).encode(), checkpoint);
      advance(c, 48);
      expect(c.districtOutput(c.people[home]!), 1);
      expect(Colony.decode(c.encode()).encode(), c.encode());
    },
  );

  test(
    'Creative keeps new names and families without destructive incidents',
    () {
      final draft = const WorldDraft(
        '202',
        EnvironmentPreset.sunlands,
        PlayMode.creative,
      );
      final region = draft.createRegion(livingTowns: true);
      final c = region.active.colony;
      expect(c.households.enabled, isTrue);
      expect(c.people, isNotEmpty);
      expect(c.startIncident(IncidentKind.outbreak, fixture: true), isFalse);
      final prior = draft.createRegion();
      expect(
        c.people.values.map((p) => p.name),
        isNot(prior.active.colony.people.values.map((p) => p.name)),
      );
      expect(
        region.frontier.first.localVillage!.name,
        isNot(prior.frontier.first.localVillage!.name),
      );
      final site = region.geography.sites.firstWhere(
        (s) => s.id != region.activeId,
      );
      final restored = SettlementRegion.decode(region.encode());
      expect(restored.siteName(site), region.siteName(site));
      expect(restored.patronAt(site.id).style, region.patronAt(site.id).style);
      expect(restored.encode(), region.encode());
      final names = {
        for (var n = 0; n < 100; n++)
          ResidentIdentity.variedName('202:home-$n'),
      };
      expect(names.length, greaterThan(90));
    },
  );
}
