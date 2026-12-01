import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/appearance.dart';
import 'package:roag_settlement/work_appearance.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/peoples.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';
import 'package:roag_settlement/world_generation.dart';

import 'colony_test.dart' show ordinaryClimate, paint;
import 'frontier_test.dart' show roadToFind;
import 'round2_habitats_test.dart' show until;

void connectGround(Colony c, Cell start, Cell goal) {
  final w = c.world,
      previous = <Cell, Cell?>{start: null},
      queue = Queue<Cell>()..add(start);
  while (queue.isNotEmpty && !previous.containsKey(goal)) {
    final at = queue.removeFirst();
    for (final n in at.neighbours) {
      if (!w.contains(n) ||
          previous.containsKey(n) ||
          w.at(n).buildingId != null ||
          [Terrain.water, Terrain.rock].contains(w.at(n).terrain)) {
        continue;
      }
      previous[n] = at;
      queue.add(n);
    }
  }
  expect(previous.containsKey(goal), isTrue);
  final route = <Cell>[];
  for (Cell? at = goal; at != null; at = previous[at]) {
    route.add(at);
  }
  for (final at in route.reversed) {
    if (c.world.at(at).path) continue;
    if (c.world.at(at).terrain == Terrain.forest) paint(c, Tool.clear, at);
    paint(c, Tool.path, at);
  }
}

SettlementRegion islesFerryTown(PlayMode mode) {
  final r = WorldDraft('202', EnvironmentPreset.tidalIsles, mode).createRegion()
        ..setSpeed(0),
      c = ordinaryClimate(r.active.colony);
  c.session.money = 1000000;
  connectGround(c, const Cell(9, 15), const Cell(11, 15));
  final village = r.localFinds.single.localVillage!;
  connectGround(c, village.root, const Cell(21, 15));
  for (final at in [const Cell(11, 14), const Cell(21, 14)]) {
    if (c.world.at(at).terrain == Terrain.forest) paint(c, Tool.clear, at);
    paint(c, Tool.ferryLanding, at);
  }
  final docks = c.places(Place.ferryLanding).map((e) => e.key).toList();
  expect(c.ferryConnectionIssue(docks[0], docks[1]), isNull);
  expect(c.connectFerry(docks[0], docks[1]), isTrue);
  // the distant community now needs real passenger journeys to the staffed market.
  final market = c
      .places(Place.market)
      .firstWhere((e) => village.contains(e.value));
  paint(c, Tool.remove, market.value);
  return r;
}

void main() {
  test(
    'new source bodies append after every legacy actor and work atlas frame',
    () {
      final now = jsonDecode(File('assets/manifest.json').readAsStringSync());
      expect(Appearance.frontierBodies, hasLength(6));
      final frames = now['culture_atlas']['frames'] as List;
      final previous = [...Appearance.renderBodies, ...WorkAppearance.poses];
      expect(
        frames.length,
        (previous.length + 6 + Appearance.regionalBodies.length) * 8,
      );
      for (var i = 0; i < previous.length; i++) {
        for (var j = 0; j < 8; j++) {
          final index = i * 8 + j;
          expect(frames[index]['body'], previous[i]);
          expect(frames[index]['rect'], [
            index % 8 * 52,
            (index ~/ 8 + (index >= 32 ? 1 : 0)) * 52,
            52,
            52,
          ]);
        }
      }
      for (final body in Appearance.frontierBodies) {
        for (final p in Appearance.palettes) {
          expect((now['frames']['person-$body-$p']['rect'] as List).skip(2), [
            12,
            12,
          ]);
        }
      }
    },
  );
  test('all 94 approved source IDs are bound without duplicate counting', () {
    final selected = (jsonDecode(
      File('../../docs/world-builder/sprite-selections/round-08.json')
          .readAsStringSync(),
    ) as List).toSet();
    final frames =
        jsonDecode(File('assets/manifest.json').readAsStringSync())['frames']
            as Map;
    expect(selected, hasLength(94));
    expect(
      selected.difference(frames.values.map((f) => f['id']).toSet()),
      isEmpty,
    );
  });
  test('generation six repeats across seeds with viable native homes, farming and distinct topology', () {
    for (final p in EnvironmentPreset.values.where((p) => p.newFrontier)) {
      for (final seed in [
        '202',
        '0',
        '1',
        '2',
        '41',
        '88',
        'oasis',
        'islands',
        'caldera',
      ]) {
        final a = WorldGeneration.create(seed, p),
            b = WorldGeneration.create(seed, p);
        expect(a.generation!.version, 6);
        expect(a.toJson(), b.toJson());
        expect(Landscape.decode(jsonEncode(a.toJson())).toJson(), a.toJson());
        expect(a.cottages.length, greaterThanOrEqualTo(8));
        expect(
          a.places.values
              .where((c) => a.at(c).place == Place.garden)
              .every((c) => frontierFarmSuitable(a, c)),
          isTrue,
        );
        expect(a.access(const Cell(2, 14)), isNotNull);
        expect(a.villageRoots, hasLength(1));
        final root = a.villageRoots.single;
        expect(a.pathRoute(a.arrival, root), isNull);
        if (p == EnvironmentPreset.tidalIsles) {
          expect(a.oceanWater.length, greaterThan(500));
        }
        if (p == EnvironmentPreset.emberlands) {
          expect(a.at(const Cell(10, 16)).terrain, Terrain.rock);
        }
      }
    }
  });
  test('Tidal Isles cargo access charts the reserved offshore harbour without replacing frontier sites', () {
    final r = islesFerryTown(PlayMode.creative), c = r.active.colony;
    final cell = c.world.cells.firstWhere(
      (at) => c.session.preview(Tool.cargoWharf, at).valid,
    );
    paint(c, Tool.cargoWharf, cell);
    expect(r.chartHarbourIssue(r.activeId), isNull);
    expect(r.chartHarbour(r.activeId), isTrue);
    expect(
      r.geography.site('site-13').environment,
      EnvironmentPreset.saltCoast,
    );
    expect(r.geography.site('site-14').environment, EnvironmentPreset.sunlands);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });
  test('legacy offers remain identical until explicit frontier opt-in; offshore site remains separate', () {
    final r = WorldDraft('202', EnvironmentPreset.plains).createRegion()
      ..setSpeed(1);
    for (var i = 0; i < 9100; i++) {
      r.update(.05);
    }
    final before = r.encode(),
        offer = jsonEncode(r.pendingDiscovery?.toJson()),
        terrain = jsonEncode(r.capital.colony.world.toJson());
    expect(r.contentVersion, 0);
    expect(r.eligibleDiscovery(Discovery.sunlands), isFalse);
    r.enableFrontiers();
    expect(r.contentVersion, 1);
    expect(jsonEncode(r.pendingDiscovery?.toJson()), offer);
    expect(jsonEncode(r.capital.colony.world.toJson()), terrain);
    expect(
      r.geography.sites
          .where((s) => s.environment.newFrontier)
          .map((s) => s.id),
      ['site-14', 'site-15', 'site-16'],
    );
    expect(r.geography.sites.any((s) => s.id == 'site-13'), isFalse);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    final legacy = SettlementRegion.decode(before);
    expect(legacy.contentVersion, 0);
    expect(legacy.encode(), before);
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} frontier charters found three viable background communities with preserved regional accounting',
      () {
        final r = WorldDraft(
          '88',
          EnvironmentPreset.plains,
          mode,
          true,
        ).createRegion()..setSpeed(0);
        r.capital.stage = DevelopmentStage.village;
        r.capital.colony.session.money = 1000000;
        final existing = r.capital.colony.encode();
        for (final d in [
          Discovery.sunlands,
          Discovery.emberlands,
          Discovery.tidalIsles,
        ]) {
          if (mode == PlayMode.survival) {
            final milestone = r.discoveryMilestones.isEmpty
                ? 'first'
                : 'season-${r.discoveryMilestones.length}';
            r.discoveryMilestones.add(milestone);
            r.pendingDiscovery = DiscoveryOffer(milestone, r.clock, [
              d,
              Discovery.commons,
              Discovery.craft,
            ]);
            expect(r.chooseDiscovery(milestone, d.id), isTrue);
          }
          final id = NewFrontierContent.environmentSite(d.environment!);
          expect(r.foundingIssue(id), isNull);
          expect(r.found(id), isTrue);
          final c = r.towns[id]!.colony;
          expect(
            c.people.values.any((p) => p.peopleKind.homeland == d.environment),
            isTrue,
          );
          expect(c.session.money, SettlementRegion.foundingAllocation);
        }
        final raw = SettlementRegion.decode(r.encode());
        expect(raw.encode(), r.encode());
        r.setSpeed(1);
        raw.setSpeed(1);
        for (var i = 0; i < 200; i++) {
          r.update(.05);
          raw.update(.05);
        }
        expect(raw.encode(), r.encode());
        expect(r.towns.values.every((t) => t.colony.clock == r.clock), isTrue);
        expect(
          r.towns.values.skip(1).any((t) => t.colony.workEarned > 0),
          isTrue,
        );
        expect(
          r.capital.foundingSpent,
          mode == PlayMode.creative ? 0 : 3 * SettlementRegion.foundingCost,
        );
        expect(
          jsonDecode(existing)['lots'],
          jsonDecode(r.capital.colony.encode())['lots'],
        );
      },
    );
  }
  for (final mode in PlayMode.values) {
    for (final p in EnvironmentPreset.values.where((p) => p.newFrontier)) {
      test(
        '${mode.label} ${p.label} natives work, retain identities, continue and expand',
        () {
          final r = WorldDraft('202', p, mode).createRegion()..setSpeed(0),
              c = ordinaryClimate(r.active.colony);
          final kinds = c.people.values.map((p) => p.peopleKind).toSet();
          expect(
            kinds,
            PeopleKind.frontier.where((k) => k.homeland == p).toSet(),
          );
          final identities = {
            for (final p in c.people.values)
              p.homeId: [p.name, p.bodyId, p.palette],
          };
          expect(r.contentVersion, 1);
          expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
          until(
            r,
            () =>
                c.workEarned > 10000 &&
                r.active.produced[TradeGood.provisions]! > 0,
          );
          r.setSpeed(1);
          final copy = SettlementRegion.decode(r.encode());
          for (var i = 0; i < 100; i++) {
            r.update(.05);
            copy.update(.05);
          }
          expect(copy.encode(), r.encode());
          r.setSpeed(0);
          expect({
            for (final p in c.people.values.where(
              (p) => identities.containsKey(p.homeId),
            ))
              p.homeId: [p.name, p.bodyId, p.palette],
          }, identities);
          if (p != EnvironmentPreset.tidalIsles) {
            c.session.money = 1000000;
            final find = r.localFinds.single;
            roadToFind(r, find);
            expect(r.exploreFrontier(find), isTrue);
            expect(r.exploreFrontier(find), isFalse);
            expect(
              c.world.pathRoute(c.world.arrival, find.localVillage!.root),
              isNotNull,
            );
          }
        },
      );
    }
    test(
      '${mode.label} new Sunlands farms hold work when their spring is removed',
      () {
        final r = WorldDraft(
              '202',
              EnvironmentPreset.sunlands,
              mode,
            ).createRegion(),
            c = r.active.colony;
        final farm = c.world.at(const Cell(5, 16)).placeId!;
        expect(c.workSourceAvailable(farm), isTrue);
        final w = c.world;
        for (final cell in w.cells.where(
          (c) =>
              w.at(c).terrain == Terrain.water &&
              (c.x - 5).abs() + (c.y - 16).abs() <= 4,
        )) {
          c.session.world = c.session.world.replace(cell, const Lot());
        }
        c.reconcile(c.session.world);
        expect(c.workSourceAvailable(farm), isFalse);
        expect(
          c.session.preview(Tool.garden, const Cell(9, 16)).valid,
          isFalse,
        );
      },
    );
    test(
      '${mode.label} Emberlands surface mineral workers produce recorded Materials',
      () {
        final r = WorldDraft(
              '202',
              EnvironmentPreset.emberlands,
              mode,
            ).createRegion(),
            c = ordinaryClimate(r.active.colony);
        c.session.money = 1000000;
        r.discoveries.add(Discovery.mineralWorks);
        expect(
          c.session.preview(Tool.mineralWorks, const Cell(9, 16)).valid,
          isTrue,
        );
        paint(c, Tool.mineralWorks, const Cell(9, 16));
        // ordinary new housing welcomes an additional individual; existing bodies stay fixed.
        paint(c, Tool.cottage, const Cell(9, 14));
        until(r, () => r.active.produced[TradeGood.materials]! > 0);
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
      },
    );
    test(
      '${mode.label} island community reconnects through an actually staffed passenger ferry',
      () {
        final r = islesFerryTown(mode),
            c = r.active.colony,
            f = c.ferries.single;
        until(r, () => f.delivered > 0);
        expect(c.ferryStaffed(f), isTrue);
        expect(f.trips, greaterThan(0));
        final find = r.localFinds.single;
        expect(r.exploreFrontier(find), isTrue);
        expect(
          c.world.pathRoute(c.world.arrival, find.localVillage!.root),
          isNotNull,
        );
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
      },
    );
  }
}
