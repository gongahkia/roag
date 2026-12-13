import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show ordinaryClimate, paint;
import 'frontier_test.dart' show roadToFind;
import 'local_development_fixture.dart';

void advanceRegion(SettlementRegion r, double seconds) {
  r.setSpeed(1);
  for (var i = 0; i < (seconds * 20).round(); i++) {
    r.update(.05);
  }
  r.setSpeed(0);
}

void main() {
  test(
    'villages growing together reserve the same names as ordered arrivals',
    () {
      final region = WorldDraft(
        '202',
        EnvironmentPreset.plains,
        PlayMode.creative,
      ).createRegion(livingTowns: true);
      final town = ordinaryClimate(region.active.colony);
      region.active.stage = DevelopmentStage.village;
      for (var i = 0; i < 5; i++) {
        expect(region.unlockParcel(EnvironmentPreset.plains), isTrue);
      }
      advanceRegion(region, 100);
      final saved = region.encode(compactTerrain: true);
      final together = SettlementRegion.decode(saved);
      final separate = SettlementRegion.decode(saved);
      for (final find in together.frontier) {
        find.localVillage?.nextGrowthAt = together.clock;
      }
      together.growVillages();
      for (final find in separate.frontier) {
        if (find.localVillage == null) continue;
        find.localVillage!.nextGrowthAt = separate.clock;
        separate.growVillages();
      }
      final people = together.active.colony.people.values;
      expect(people.length, greaterThan(town.people.length + 1));
      expect(people.map((r) => r.name).toSet(), hasLength(people.length));
      expect(together.encode(), separate.encode());
      final copy = SettlementRegion.decode(
        together.encode(compactTerrain: true),
      );
      expect(copy.encode(), together.encode());
    },
  );

  test('automatic local growth preserves unrelated player history and only refunds the player edit', () {
    final r = WorldDraft('202', EnvironmentPreset.plains).createRegion(),
        c = ordinaryClimate(r.active.colony);
    c.session.money = 1000000;
    developLocally(r);
    r.active.stage = DevelopmentStage.village;
    r.unlockParcel(EnvironmentPreset.plains);
    final village = r.frontier
        .singleWhere((f) => f.localVillage != null)
        .localVillage!;
    expect(village.homes.length, 4);
    paint(c, Tool.workshop, const Cell(8, 14));
    advanceRegion(r, 151);
    expect(village.homes.length, 5);
    final money = c.session.money, homes = village.homes.toList();
    expect(c.session.undo(), isTrue);
    c.reconcile(c.session.world);
    expect(c.session.money, money + 16000);
    expect(c.world.at(const Cell(8, 14)).place, isNull);
    expect(homes.every(c.world.cottages.containsKey), isTrue);
    expect(c.session.redo(), isTrue);
    c.reconcile(c.session.world);
    expect(c.session.money, money);
    expect(homes.every(c.world.cottages.containsKey), isTrue);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });

  test('old regional villages remain separate and old unmet markers can reveal local communities safely', () {
    final original = WorldDraft(
      '202',
      EnvironmentPreset.plains,
      PlayMode.creative,
    ).createRegion().active.colony.world;
    final parcel = original.adjoining(
      LandDirection.east,
      EnvironmentPreset.plains,
    );
    final world = original.appendParcel(
      parcel,
      ParcelTerrain.generate(original, parcel.biome),
    );
    final r = SettlementRegion.fromColony(
      Colony(LandscapeSession(world)),
      progression: ProgressionMode.freeBuild,
    );
    expect(r.discover('site-01'), isTrue);
    expect(r.found('site-01'), isTrue);
    final remote = r.towns['site-01']!;
    paint(remote.colony, Tool.cottage, const Cell(2, 14));
    remote
      ..selfGrowing = true
      ..nextGrowthAt = r.clock + 150;
    final old =
        FrontierFind('site-00', 0, const Cell(43, 15), FrontierKind.village)
          ..villageSite = 'site-01'
          ..claimedAt = r.clock;
    r.frontier.add(old);
    final saved = r.encode();
    expect(jsonDecode(saved)['frontier']['version'], 1);
    final copy = SettlementRegion.decode(saved);
    expect(copy.encode(), saved);
    expect(copy.frontier.single.localVillage, isNull);
    expect(copy.towns['site-01']!.colony.world.cottages.length, 1);
    final fresh = SettlementRegion.fromColony(
      Colony(LandscapeSession(world)),
      progression: ProgressionMode.freeBuild,
    );
    final find = FrontierFind(
      'site-00',
      0,
      const Cell(43, 15),
      FrontierKind.village,
    );
    fresh.frontier.add(find);
    roadToFind(fresh, find);
    final before = fresh.active.colony.world;
    expect(fresh.exploreFrontier(find), isTrue);
    expect(find.localVillage, isNotNull);
    expect(find.villageSite, isNull);
    expect(fresh.towns.length, 1);
    for (final cell in before.cells.where(
      (c) => before.at(c).buildingId != null || before.at(c).path,
    )) {
      expect(fresh.active.colony.world.at(cell), before.at(cell));
    }
    expect(SettlementRegion.decode(fresh.encode()).encode(), fresh.encode());
  });

  test('eight layout families generate connected irregular lanes, separate native plots and stable variants', () {
    final signatures = <String>{}, looks = <String>{};
    for (final layout in VillagePlan.layouts.keys) {
      final world = WorldDraft(
        '202',
        EnvironmentPreset.plains,
        PlayMode.creative,
      ).createRegion().active.colony.world;
      final area = world.adjoining(
        LandDirection.east,
        EnvironmentPreset.plains,
      );
      final terrain = ParcelTerrain.generate(world, area.biome);
      final plan = VillagePlan.generate(world, area, terrain, layout: layout)!;
      plan.stamp(terrain, area);
      final next = world.appendParcel(
        area,
        terrain,
        counter: plan.counter,
        roots: [plan.village.root],
      );
      final connected = next.pathComponent(plan.village.root);
      for (final entry in plan.patch.entries) {
        if (entry.value.path) expect(connected, contains(entry.key));
        if (entry.value.buildingId != null) {
          expect(next.access(entry.key), isNotNull);
        }
        expect(area.contains(entry.key.x, entry.key.y), isTrue);
      }
      expect(plan.village.homes.length, inInclusiveRange(4, 6));
      expect(
        plan.patch.values
            .where((l) => l.cottage != null)
            .map((l) => l.cottage)
            .toSet()
            .length,
        greaterThan(1),
      );
      final roads = VillagePlan.roads(layout, 0).toList()
        ..sort((a, b) => a.y != b.y ? a.y.compareTo(b.y) : a.x.compareTo(b.x));
      signatures.add(roads.map((c) => '${c.x},${c.y}').join(';'));
      looks.add(
        plan.patch.entries
            .map(
              (e) =>
                  '${e.key.x - plan.village.origin.x},${e.key.y - plan.village.origin.y}:${e.value.cottage}:${e.value.place}:${e.value.path}',
            )
            .join(';'),
      );
      expect(Landscape.decode(next.encode()).encode(), next.encode());
    }
    expect(signatures, hasLength(8));
    expect(looks, hasLength(8));
  });
  test('seeded village forms vary across seeds and preserve untouched original terrain in every biome and direction', () {
    final layouts = <String>{}, orientations = <int>{};
    for (var seed = 1; seed <= 32; seed++) {
      final r = WorldDraft(
        '$seed',
        EnvironmentPreset.plains,
        PlayMode.creative,
      ).createRegion();
      final old = r.active.colony.world;
      final direction = LandDirection.values[seed % 4],
          biome = LandParcel.biomes[seed % LandParcel.biomes.length];
      expect(r.unlockParcel(biome, direction: direction), isTrue);
      final village = r.frontier
          .singleWhere((f) => f.kind == FrontierKind.village)
          .localVillage!;
      layouts.add(village.layout);
      orientations.add(village.orientation);
      for (final cell in old.cells) {
        expect(r.active.colony.world.at(cell), old.at(cell));
      }
      expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    }
    expect(layouts.length, greaterThanOrEqualTo(6));
    expect(orientations.length, greaterThanOrEqualTo(6));
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} village residents work before connection, share real routes afterward and retain clickable homes on reload',
      () {
        final r = WorldDraft(
          '202',
          EnvironmentPreset.plains,
          mode,
        ).createRegion();
        final c = ordinaryClimate(r.active.colony);
        c.session.money = 1000000;
        if (mode == PlayMode.survival) developLocally(r);
        r.active.stage = DevelopmentStage.village;
        expect(r.unlockParcel(EnvironmentPreset.plains), isTrue);
        final find = r.frontier.singleWhere(
              (f) => f.kind == FrontierKind.village,
            ),
            v = find.localVillage!;
        expect(r.towns.length, 1);
        expect(r.activeId, 'site-00');
        expect(c.world.pathRoute(c.world.arrival, v.root), isNull);
        expect(r.frontierIssue(find), contains('continuous road'));
        expect(v.homes.every((id) => c.people[id]!.arrived), isTrue);
        advanceRegion(r, 20);
        expect(v.homes.any((id) => c.people[id]!.workedSeconds > 0), isTrue);
        final localAccess = c.world.access(c.world.cottages[v.homes.first]!)!;
        expect(c.world.pathRoute(c.world.arrival, localAccess), isNull);
        roadToFind(r, find);
        expect(c.world.pathRoute(c.world.arrival, localAccess), isNotNull);
        expect(r.exploreFrontier(find), isTrue);
        expect(r.towns.length, 1);
        final target = InteriorTarget.at(c, c.world.cottages[v.homes.first]!)!;
        expect(target.occupant(c)!.homeId, v.homes.first);
        final saved = r.encode(),
            restored = SettlementRegion.decode(r.encode());
        expect(restored.encode(), saved);
        r.setSpeed(1);
        restored.setSpeed(1);
        for (var i = 0; i < 600; i++) {
          r.update(.05);
          restored.update(.05);
        }
        expect(restored.encode(), r.encode());
        expect(c.world.contains(c.people[v.homes.first]!.cell), isTrue);
      },
    );
  }
  test('an unemployed village resident autonomously travels into the original town for a reachable job', () {
    final r = WorldDraft(
      '202',
      EnvironmentPreset.plains,
      PlayMode.creative,
    ).createRegion();
    final c = ordinaryClimate(r.active.colony);
    paint(c, Tool.workshop, const Cell(2, 14));
    r.unlockParcel(EnvironmentPreset.plains);
    final find = r.frontier.singleWhere((f) => f.kind == FrontierKind.village),
        v = find.localVillage!;
    // remove a local workplace to create an actual vacancy-driven commute.
    final localWorkshop = c.world.places.entries.firstWhere(
      (e) => v.contains(e.value) && c.kind(e.key) == Place.workshop,
    );
    paint(c, Tool.remove, localWorkshop.value);
    advanceRegion(r, 18);
    final originJob = c.places(Place.workshop).single.key;
    expect(v.homes.every((id) => c.people[id]!.workId != originJob), isTrue);
    roadToFind(r, find);
    r.setSpeed(1);
    var crossed = false;
    for (var i = 0; i < 1200; i++) {
      r.update(.05);
      crossed |= v.homes.any(
        (id) => c.people[id]!.workId == originJob && c.people[id]!.x < 40,
      );
    }
    expect(crossed, isTrue);
    expect(
      v.homes.any(
        (id) =>
            c.people[id]!.workId == originJob &&
            c.people[id]!.workedSeconds > 0,
      ),
      isTrue,
    );
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} multiple discovered villages share roads and real cross-village employment',
      () {
        final r = WorldDraft(
              '202',
              EnvironmentPreset.plains,
              mode,
            ).createRegion(),
            c = ordinaryClimate(r.active.colony);
        c.session.money = 1000000;
        if (mode == PlayMode.survival) developLocally(r);
        r.active.stage = DevelopmentStage.village;
        expect(r.unlockParcel(EnvironmentPreset.plains), isTrue);
        expect(r.unlockParcel(EnvironmentPreset.plains), isTrue);
        final finds = r.frontier.where((f) => f.localVillage != null).toList(),
            first = finds.first.localVillage!,
            second = finds.last.localVillage!;
        expect(c.world.villageRoots, hasLength(2));
        expect({
          ...first.homes,
          ...second.homes,
        }, hasLength(first.homes.length + second.homes.length));
        final localWorkshop = c.world.places.entries.firstWhere(
          (p) => first.contains(p.value) && c.kind(p.key) == Place.workshop,
        );
        paint(c, Tool.remove, localWorkshop.value);
        for (var i = 0; i < 2; i++) {
          final plot = c.world.cells.firstWhere(
            (cell) =>
                second.contains(cell) &&
                !c.world.occupied(cell) &&
                c.world.at(cell).terrain == Terrain.ground &&
                c.world.at(cell).scenery == Scenery.none &&
                c.world.access(cell) != null,
          );
          paint(c, Tool.garden, plot);
        }
        advanceRegion(r, 18);
        final destinationJobs = c.world.places.entries
            .where(
              (p) =>
                  second.contains(p.value) && c.kind(p.key)!.workCapacity > 0,
            )
            .map((p) => p.key)
            .toSet();
        expect(
          first.homes.every(
            (id) => !destinationJobs.contains(c.people[id]!.workId),
          ),
          isTrue,
        );
        for (final find in finds) {
          roadToFind(r, find);
        }
        expect(c.world.pathRoute(first.root, second.root), isNotNull);
        var workedThere = false;
        r.setSpeed(1);
        for (var i = 0; i < 1400; i++) {
          r.update(.05);
          workedThere |= first.homes.any((id) {
            final person = c.people[id]!;
            return destinationJobs.contains(person.workId) &&
                second.contains(person.cell) &&
                person.activity == Activity.working &&
                person.workedSeconds > 0;
          });
        }
        r.setSpeed(0);
        expect(workedThere, isTrue);
        expect(r.towns.length, 1);
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
      },
    );
  }
  test('purchased village footprints, entries and identities survive player Undo and Redo', () {
    final r = WorldDraft(
          '202',
          EnvironmentPreset.plains,
          PlayMode.creative,
        ).createRegion(),
        c = r.active.colony;
    paint(c, Tool.cottage, const Cell(2, 14));
    final own = c.world.at(const Cell(2, 14)).cottageId;
    c.session.undo();
    c.reconcile(c.session.world);
    r.unlockParcel(EnvironmentPreset.plains, direction: LandDirection.west);
    final v = r.frontier
        .singleWhere((f) => f.kind == FrontierKind.village)
        .localVillage!;
    final homes = v.homes.toList(), root = v.root;
    expect(c.session.redo(), isTrue);
    c.reconcile(c.session.world);
    expect(c.world.at(const Cell(2, 14)).cottageId, own);
    expect(c.session.undo(), isTrue);
    c.reconcile(c.session.world);
    expect(c.world.at(const Cell(2, 14)).cottageId, isNull);
    expect(homes.every(c.world.cottages.containsKey), isTrue);
    expect(c.world.villageRoots, contains(root));
    expect(homes.every(c.people.containsKey), isTrue);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });
  test('new arrivals use their reachable local entry and missing entries can be repaired', () {
    final r = WorldDraft(
          '202',
          EnvironmentPreset.plains,
          PlayMode.creative,
        ).createRegion(),
        c = ordinaryClimate(r.active.colony);
    r.unlockParcel(EnvironmentPreset.plains);
    final v = r.frontier
        .singleWhere((f) => f.kind == FrontierKind.village)
        .localVillage!;
    final root = v.root;
    paint(c, Tool.remove, root);
    expect(c.world.activePaths.contains(root), isFalse);
    paint(c, Tool.path, root);
    expect(c.world.activePaths.contains(root), isTrue);
    final plot = c.world.cells.firstWhere(
      (cell) =>
          v.contains(cell) &&
          !c.world.occupied(cell) &&
          c.world.at(cell).terrain == Terrain.ground &&
          c.world.at(cell).scenery == Scenery.none &&
          c.world.access(cell) != null,
    );
    paint(c, Tool.cottage, plot);
    final id = c.world.at(plot).cottageId!;
    advanceRegion(r, 8);
    expect(c.people[id]!.arrived, isTrue);
    expect(c.people[id]!.x, greaterThanOrEqualTo(40));
  });
  test(
    'invalid local village metadata and duplicate arrival points are rejected',
    () {
      final r = WorldDraft(
        '202',
        EnvironmentPreset.plains,
        PlayMode.creative,
      ).createRegion();
      r.unlockParcel(EnvironmentPreset.plains);
      final text = r.encode();
      for (final field in [
        'root',
        'origin',
        'orientation',
        'homes',
        'growthPlots',
        'nextGrowthAt',
      ]) {
        final bad = jsonDecode(text),
            find = (bad['frontier']['finds'] as List).singleWhere(
              (f) => f['kind'] == 'village',
            );
        find['local'][field] = switch (field) {
          'root' || 'origin' => [-999, -999],
          'orientation' => 9,
          'homes' => ['home-999999'],
          'growthPlots' => [
            [999, 999],
          ],
          _ => -1,
        };
        expect(
          () => SettlementRegion.decode(jsonEncode(bad)),
          throwsFormatException,
        );
      }
      final bad = jsonDecode(text);
      bad['towns'][0]['colony']['villageRoots']['cells'].add(
        bad['towns'][0]['colony']['villageRoots']['cells'][0],
      );
      expect(
        () => SettlementRegion.decode(jsonEncode(bad)),
        throwsFormatException,
      );
    },
  );
}
