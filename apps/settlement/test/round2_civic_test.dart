import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/build_art.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_creation.dart';

import 'civic_fixture.dart';
import 'colony_test.dart' show paint;
import 'frontier_test.dart' show roadToFind;
import 'local_village_test.dart' show advanceRegion;
import 'round2_habitats_test.dart' show id, until;

void main() {
  test('all 19 selected civic sources have native loaded bindings and separate interior cells', () {
    final plan = jsonDecode(
      File('../../docs/world-builder/sprite-selections/round-02-plan.json')
          .readAsStringSync(),
    );
    final manifest =
        jsonDecode(File('assets/manifest.json').readAsStringSync())['frames']
            as Map;
    final selected = plan['slices'][2]['sprites'] as List;
    expect(selected, hasLength(19));
    for (final s in selected) {
      final frames = manifest.entries
          .where((e) => e.value['id'] == s['id'])
          .toList();
      expect(frames, isNotEmpty, reason: s['id']);
      expect(
        frames.any((e) => BuildArt.civicSprites.contains(e.key)),
        isTrue,
        reason: s['id'],
      );
      for (final f in frames) {
        expect(f.value['rect'], s['rect']);
        expect((f.value['rect'] as List).skip(2), [12, 12]);
      }
    }
    for (final p in Place.values.where(
      (p) => p.civicVenue && InteriorTarget.buildings.contains(p),
    )) {
      final plan = InteriorPlan(InteriorKind.building, place: p);
      final cells = <Cell>{};
      for (final o in plan.objects) {
        expect(plan.contains(o.cell), isTrue);
        expect(plan.edge(o.cell), isFalse);
        expect(cells.add(o.cell), isTrue);
        expect(InteriorPlan.actorCells.contains(o.cell), isFalse);
      }
      expect(plan.objects, isNotEmpty);
      expect(
        p.visitorCapacity + p.workCapacity,
        lessThanOrEqualTo(InteriorPlan.actorCells.length),
      );
    }
  });
  test('new charters are permanent seasonal choices; stored offers and pre-civic checkpoints remain compatible', () {
    final r = civicTown(PlayMode.survival, populated: false, charters: false);
    expect(r.toolAvailable(Tool.archive), isFalse);
    expect(r.toolAvailable(Tool.civicPalace), isFalse);
    expect(
      r.capital.colony.session.preview(Tool.archive, const Cell(4, 16)).valid,
      isFalse,
    );
    final money = r.treasury;
    for (final d in [Discovery.archive, Discovery.civicPalace]) {
      final milestone = r.discoveryMilestones.isEmpty ? 'first' : 'season-1';
      r.discoveryMilestones.add(milestone);
      r.pendingDiscovery = DiscoveryOffer(milestone, r.clock, [
        d,
        Discovery.commons,
        Discovery.craft,
      ]);
      final before = r.encode(), copy = SettlementRegion.decode(before);
      expect(copy.encode(), before);
      expect(copy.pendingDiscovery!.choices, r.pendingDiscovery!.choices);
      expect(r.chooseDiscovery(milestone, d.id), isTrue);
      expect(r.chooseDiscovery(milestone, d.id), isFalse);
    }
    expect(r.treasury, money);
    expect(r.toolAvailable(Tool.archive), isTrue);
    expect(r.toolAvailable(Tool.civicPalace), isTrue);
    for (final fixture in ['test/fixtures/goal09-town.json']) {
      final c = Colony.decode(File(fixture).readAsStringSync());
      expect(c.people.values.every((p) => p.heritageBenefitUntil < 0), isTrue);
      expect(Colony.decode(c.encode()).encode(), c.encode());
    }
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} civic construction prices, new home identities, relocation and history survive reload',
      () {
        final r = civicTown(mode, populated: false),
            c = r.capital.colony,
            money = c.session.money;
        for (final (t, cell) in civicPlots) {
          paint(c, t, cell);
        }
        paint(c, Tool.gableCottage, const Cell(2, 14));
        paint(c, Tool.courtyardHouse, const Cell(4, 14));
        final price = civicPlots.fold<int>(
          10000,
          (n, p) => n + Rules.cost(p.$1.name),
        );
        expect(
          c.session.money,
          money - (mode == PlayMode.creative ? 0 : price),
        );
        final house = c.world.at(const Cell(2, 14)).cottageId!,
            person = c.people[house]!,
            body = person.bodyId,
            name = person.name;
        expect(c.world.at(const Cell(2, 14)).cottage, 5);
        expect(c.world.at(const Cell(4, 14)).cottage, 6);
        final move = evaluateMove(
          c.world,
          const Cell(2, 14),
          const Cell(3, 14),
        );
        expect(move.valid, isTrue);
        expect(c.session.relocate(move), isTrue);
        c.reconcile(c.session.world);
        expect(c.people[house]!.bodyId, body);
        expect(c.people[house]!.name, name);
        expect(c.session.undo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.world.cottages[house], const Cell(2, 14));
        expect(c.session.redo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.world.cottages[house], const Cell(3, 14));
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
      },
    );
    test(
      '${mode.label} real archive research and stewardship support completed visits and resume exactly',
      () {
        final r = civicTown(mode),
            c = r.capital.colony,
            archive = id(c, 4, 16),
            palace = id(c, 6, 16);
        expect(c.hasArchiveResearch, isFalse);
        expect(c.staffed(archive), isFalse);
        expect(c.staffed(palace), isFalse);
        c.completeCivicVisit(c.people.values.first);
        expect(c.people.values.first.heritageStrength, 0);
        until(
          r,
          () =>
              c.hasArchiveResearch &&
              c.workers(palace) > 0 &&
              c.people.values.any((p) => p.heritageStrength == 6),
        );
        expect(
          c.session.conditions[archive]!.productive,
          greaterThanOrEqualTo(Rules.archiveResearch),
        );
        expect(c.workEarned, greaterThan(0));
        expect(
          c.civicSupport(const Cell(2, 16), Place.archive, 6, research: true),
          isTrue,
        );
        expect(c.civicSupport(const Cell(2, 16), Place.civicPalace, 4), isTrue);
        final person = c.people.values.firstWhere(
          (p) => p.heritageStrength == 6 && p.heritageBenefitUntil > c.clock,
        );
        expect(c.contributions(person)['Civic fellowship'], 6);
        final before = r.encode(), copy = SettlementRegion.decode(before);
        expect(copy.encode(), before);
        r.setSpeed(1);
        copy.setSpeed(1);
        for (var i = 0; i < 200; i++) {
          r.update(.05);
          copy.update(.05);
        }
        expect(copy.encode(), r.encode());
        r.setSpeed(0);
        final civicIds = c.world.places.keys
            .where((id) => c.kind(id)!.civicVenue)
            .toList();
        int visits() => civicIds.fold(
          0,
          (n, id) => n + (c.session.conditions[id]?.uses ?? 0),
        );
        final uses = visits();
        paint(c, Tool.remove, const Cell(1, 15));
        final earned = c.workEarned;
        advanceRegion(r, 10);
        expect(c.workEarned, earned);
        expect(visits(), uses);
        expect(c.hasArchiveResearch, isFalse);
        expect(
          c.civicSupport(const Cell(2, 16), Place.civicPalace, 4),
          isFalse,
        );
      },
    );
    test(
      '${mode.label} themed ruins preserve one-off rewards and restore real native sites using paid/free construction and Undo',
      () {
        final r = civicTown(mode), c = r.capital.colony;
        r.capital.stage = DevelopmentStage.village;
        expect(r.unlockParcel(EnvironmentPreset.plains), isTrue);
        final find = r.frontier.singleWhere(
          (f) => f.kind == FrontierKind.ruins,
        );
        expect(find.ruinTheme, isNotNull);
        // exercise every restored site without relying on one seeded theme in this fixture.
        find.ruinTheme = RuinTheme.colonnade;
        roadToFind(r, find, prepareTerrain: true);
        // keep an adjacent road but reserve a native cell for the monument.
        paint(c, Tool.remove, find.cell);
        expect(r.frontierIssue(find), isNull);
        expect(r.ruinRestorationIssue(find), contains('Explore'));
        final money = c.session.money, reward = r.frontierReward(find);
        expect(r.exploreFrontier(find), isTrue);
        expect(c.session.money, money + reward);
        expect(r.exploreFrontier(find), isFalse);
        expect(r.ruinRestorationIssue(find), isNull);
        expect(r.restoreRuin(find), isTrue);
        expect(c.world.at(find.cell).place, Place.ancientColumn);
        final restored = id(c, find.cell.x, find.cell.y);
        expect(
          c.session.money,
          money +
              reward -
              (mode == PlayMode.creative ? 0 : Rules.cost('ancientColumn')),
        );
        expect(r.restoreRuin(find), isFalse);
        expect(r.exploreFrontier(find), isFalse);
        expect(c.session.undo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.world.at(find.cell).place, isNull);
        expect(c.session.redo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.world.at(find.cell).placeId, restored);
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
        expect(r.frontierCoins(r.activeId), reward);
      },
    );
  }
  test('buried Archives need real research for restoration and start their own work from zero', () {
    final r = civicTown(PlayMode.creative), c = r.capital.colony;
    expect(r.unlockParcel(EnvironmentPreset.plains), isTrue);
    final find = r.frontier.singleWhere((f) => f.kind == FrontierKind.ruins)
      ..ruinTheme = RuinTheme.buriedArchive;
    roadToFind(r, find, prepareTerrain: true);
    paint(c, Tool.remove, find.cell);
    expect(r.exploreFrontier(find), isTrue);
    expect(r.ruinRestorationIssue(find), contains('30 seconds'));
    until(r, () => c.hasArchiveResearch);
    expect(r.restoreRuin(find), isTrue);
    final archive = c.world.at(find.cell).placeId!;
    expect(c.kind(archive), Place.archive);
    expect(c.session.conditions[archive]?.productive ?? 0, 0);
    expect(InteriorTarget.at(c, find.cell)!.kind, InteriorKind.building);
    final restored = SettlementRegion.decode(r.encode());
    expect(restored.encode(), r.encode());
    until(
      r,
      () =>
          c.workers(archive) > 0 &&
          (c.session.conditions[archive]?.productive ?? 0) > 0,
    );
    expect(c.session.conditions[archive]!.productive, greaterThan(0));
    expect(r.exploreFrontier(find), isFalse);
  });
  test('all four ruin themes occur deterministically; legacy unthemed markers, occupied cells and malformed metadata retain strict boundaries', () {
    final themes = <RuinTheme>{};
    for (var seed = 200; seed < 216; seed++) {
      final r = WorldDraft(
        '$seed',
        EnvironmentPreset.plains,
        PlayMode.creative,
      ).createRegion();
      r.unlockParcel(EnvironmentPreset.plains);
      final f = r.frontier.singleWhere((f) => f.kind == FrontierKind.ruins);
      themes.add(f.ruinTheme!);
      final encoded = r.encode();
      expect(SettlementRegion.decode(encoded).encode(), encoded);
    }
    expect(themes, RuinTheme.values.toSet());
    final r = civicTown(PlayMode.creative), c = r.capital.colony;
    r.unlockParcel(EnvironmentPreset.plains);
    final find = r.frontier.singleWhere((f) => f.kind == FrontierKind.ruins),
        encoded = r.encode();
    for (final edit in <void Function(Map)>[
      (d) => (d['frontier']['finds'] as List).firstWhere(
        (f) => f['kind'] == 'treasure',
      )['ruinTheme'] = 'gate',
      (d) => (d['frontier']['finds'] as List).firstWhere(
        (f) => f['kind'] == 'ruins',
      )['ruinTheme'] = 'unknown',
      (d) => d['frontier']['version'] = 2,
    ]) {
      final bad = jsonDecode(encoded) as Map;
      edit(bad);
      expect(
        () => SettlementRegion.decode(jsonEncode(bad)),
        throwsFormatException,
      );
    }
    final legacy = jsonDecode(encoded);
    for (final f in legacy['frontier']['finds']) {
      f.remove('ruinTheme');
    }
    legacy['frontier']['version'] = 2;
    final old = SettlementRegion.decode(jsonEncode(legacy));
    expect(
      old.frontier.firstWhere((f) => f.kind == FrontierKind.ruins).sprite,
      'ruin-column',
    );
    find.ruinTheme = RuinTheme.colonnade;
    roadToFind(r, find, prepareTerrain: true);
    expect(r.exploreFrontier(find), isTrue);
    final before = r.encode();
    expect(r.restoreRuin(find), isFalse);
    expect(r.encode(), before);
    paint(c, Tool.remove, find.cell);
    paint(c, Tool.gableCottage, find.cell);
    final occupied = r.encode();
    expect(r.restoreRuin(find), isFalse);
    expect(r.encode(), occupied);
  });
  test('new villages vary civic spaces and house styles without mutating already generated villages', () {
    final civic = <Place>{}, homes = <int>{}, layouts = <String>{};
    for (var seed = 100; seed < 128; seed++) {
      final r = WorldDraft(
        '$seed',
        EnvironmentPreset.plains,
        PlayMode.creative,
      ).createRegion();
      r.unlockParcel(EnvironmentPreset.plains);
      final v = r.frontier
          .singleWhere((f) => f.kind == FrontierKind.village)
          .localVillage!;
      layouts.add(v.layout);
      civic.addAll(
        r.active.colony.world.places.entries
            .where((e) => v.contains(e.value))
            .map((e) => r.active.colony.kind(e.key)!)
            .where((p) => p.civicVenue),
      );
      homes.addAll(
        v.homes.map(
          (h) => r.active.colony.world
              .at(r.active.colony.world.cottages[h]!)
              .cottage!,
        ),
      );
      final text = r.encode();
      expect(SettlementRegion.decode(text).encode(), text);
    }
    expect(civic.length, greaterThanOrEqualTo(6));
    expect(homes, containsAll([5, 6]));
    expect(layouts.length, greaterThanOrEqualTo(6));
  });
  test('nearby independent communities cannot share archive support across a broken road', () {
    final r = civicTown(PlayMode.creative), c = r.capital.colony;
    until(r, () => c.hasArchiveResearch);
    expect(
      c.civicSupport(const Cell(2, 16), Place.archive, 6, research: true),
      isTrue,
    );
    paint(c, Tool.remove, const Cell(3, 15));
    final w = c.world;
    c.session.world = Landscape(
      w.seed,
      w.width,
      w.height,
      w.lots,
      nextCottageId: w.nextCottageId,
      generation: w.generation,
      villageRoots: [const Cell(4, 15)],
    );
    c.reconcile(c.session.world);
    expect(c.placeAccess(id(c, 2, 16)), isNotNull);
    expect(c.placeAccess(id(c, 4, 16)), isNotNull);
    expect(
      c.civicSupport(const Cell(2, 16), Place.archive, 6, research: true),
      isFalse,
    );
    expect(c.hasArchiveResearch, isFalse);
  });
  test('optional civic rewards decode strictly and legacy checkpoint output has no civic reward fields', () {
    final r = civicTown(PlayMode.creative), c = r.capital.colony;
    final before = jsonDecode(c.encode());
    expect(
      (before['colony']['residents'] as List).every(
        (p) => !p.containsKey('heritage'),
      ),
      isTrue,
    );
    until(
      r,
      () => c.people.values.any((p) => p.heritageBenefitUntil > c.clock),
    );
    final encoded = c.encode();
    for (final raw in [
      null,
      {'until': c.clock + 76, 'strength': 3},
      {'until': c.clock, 'strength': 7},
      {'until': c.clock, 'strength': 2},
      {'strength': 3},
    ]) {
      final bad = jsonDecode(encoded);
      bad['colony']['residents'][0]['heritage'] = raw;
      expect(() => Colony.decode(jsonEncode(bad)), throwsFormatException);
    }
    expect(Colony.decode(encoded).encode(), encoded);
  });
}
