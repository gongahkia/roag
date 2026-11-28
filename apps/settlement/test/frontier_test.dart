import 'dart:collection';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/housing_appearance.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/local_development.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show ordinaryClimate, paint;
import 'local_development_fixture.dart';

void roadToFind(
  SettlementRegion r,
  FrontierFind find, {
  bool prepareTerrain = false,
}) {
  final c = r.active.colony, world = c.world;
  final previous = <Cell, Cell?>{world.arrival: null},
      queue = Queue<Cell>()..add(world.arrival);
  while (queue.isNotEmpty && !previous.containsKey(find.cell)) {
    final current = queue.removeFirst();
    for (final next in current.neighbours) {
      if (!world.contains(next) ||
          previous.containsKey(next) ||
          world.at(next).buildingId != null ||
          !prepareTerrain &&
              [Terrain.rock, Terrain.water].contains(world.at(next).terrain)) {
        continue;
      }
      previous[next] = current;
      queue.add(next);
    }
  }
  expect(previous.containsKey(find.cell), isTrue);
  final cells = <Cell>[];
  for (Cell? cell = find.cell; cell != null; cell = previous[cell]) {
    cells.add(cell);
  }
  for (final cell in cells.reversed) {
    var lot = c.world.at(cell);
    if (lot.path) continue;
    if (prepareTerrain && [Terrain.water, Terrain.rock].contains(lot.terrain)) {
      c.session.world = c.world.replace(cell, const Lot());
      c.reconcile(c.session.world);
      lot = c.world.at(cell);
    }
    if ([Terrain.forest, Terrain.marsh].contains(lot.terrain) ||
        lot.scenery == Scenery.oak) {
      paint(c, Tool.clear, cell);
    }
    paint(c, Tool.path, cell);
  }
}

void main() {
  test('Survival gates local development and prices; Creative and legacy retain their rules', () {
    final r = WorldDraft('202', EnvironmentPreset.plains).createRegion();
    r.capital.stage = DevelopmentStage.village;
    r.capital.colony.session.money = 1000000;
    final before = r.encode();
    expect(
      r.expansionIssue(EnvironmentPreset.plains),
      contains('improved tiles'),
    );
    expect(r.unlockParcel(EnvironmentPreset.plains), isFalse);
    expect(r.discover('site-01'), isFalse);
    expect(r.encode(), before);
    developLocally(r);
    final d = LocalDevelopment.of(r.capital);
    expect(d.tiles, 20);
    expect(d.kinds, 3);
    expect(r.discoveryPrice, 10000);
    final money = r.capital.colony.session.money;
    expect(r.discover('site-01'), isTrue);
    expect(r.capital.colony.session.money, money - 10000);
    expect(r.discoveryPrice, 15000);
    expect(r.unlockParcel(EnvironmentPreset.plains), isTrue);
    expect(r.parcelImprovements, 12);
    final creative = WorldDraft(
      '202',
      EnvironmentPreset.plains,
      PlayMode.creative,
    ).createRegion();
    expect(creative.unlockParcel(EnvironmentPreset.plains), isTrue);
    final legacy = SettlementRegion.fromColony(r.capital.colony);
    expect(legacy.discoveryPrice, 2000);
  });
  test('disconnected buildings and dirt paths do not satisfy local gates', () {
    final r = WorldDraft('202', EnvironmentPreset.plains).createRegion();
    developLocally(r);
    final c = r.capital.colony;
    paint(c, Tool.path, const Cell(7, 16));
    expect(LocalDevelopment.of(r.capital).tiles, 20);
    paint(c, Tool.remove, const Cell(1, 15));
    expect(LocalDevelopment.of(r.capital).tiles, 0);
  });
  test('seeded finds occupy distinct native cells in each surface biome and direction', () {
    for (final biome in LandParcel.biomes) {
      for (final direction in LandDirection.values) {
        final r = WorldDraft(
          '202',
          EnvironmentPreset.plains,
          PlayMode.creative,
        ).createRegion();
        expect(r.unlockParcel(biome, direction: direction), isTrue);
        expect(
          r.frontier.map((f) => f.kind).toSet(),
          FrontierKind.values.toSet(),
        );
        expect(r.frontier.map((f) => f.cell).toSet(), hasLength(3));
        for (final find in r.frontier) {
          expect(
            r.active.colony.world.parcel!.contains(find.cell.x, find.cell.y),
            isTrue,
          );
          expect(r.active.colony.world.at(find.cell).terrain, Terrain.ground);
        }
        final encoded = r.encode();
        expect(SettlementRegion.decode(encoded).encode(), encoded);
        final same = WorldDraft(
          '202',
          EnvironmentPreset.plains,
          PlayMode.creative,
        ).createRegion();
        same.unlockParcel(biome, direction: direction);
        expect(same.encode(), encoded);
      }
    }
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} connects finds, collects rewards once, and resumes a living village',
      () {
        final r = WorldDraft(
          '202',
          EnvironmentPreset.plains,
          mode,
        ).createRegion();
        r.capital.stage = DevelopmentStage.village;
        r.capital.colony.session.money = 1000000;
        if (mode == PlayMode.survival) developLocally(r);
        expect(r.unlockParcel(EnvironmentPreset.plains), isTrue);
        final c = ordinaryClimate(r.capital.colony);
        final initial = r.encode();
        for (final find in r.frontier) {
          expect(r.exploreFrontier(find), isFalse);
        }
        expect(r.encode(), initial);
        for (final find in r.frontier.toList()) {
          roadToFind(r, find);
          final money = c.session.money, reward = r.frontierReward(find);
          expect(r.exploreFrontier(find), isTrue);
          expect(c.session.money, money + reward);
          final claimed = r.encode();
          expect(r.exploreFrontier(find), isFalse);
          expect(r.encode(), claimed);
          if (find.kind == FrontierKind.treasure) {
            expect(find.visibleIn(c.world), isFalse);
          }
        }
        expect(r.capital.supplied[TradeGood.materials], 2);
        final village = r.frontier
            .singleWhere((f) => f.kind == FrontierKind.village)
            .localVillage!;
        final initialHomes = village.homes.length;
        expect(initialHomes, inInclusiveRange(4, 6));
        expect(village.homes.every((id) => c.people[id]!.arrived), isTrue);
        expect(r.towns.length, 1);
        expect(r.activeId, 'site-00');
        final restored = SettlementRegion.decode(r.encode());
        expect(restored.encode(), r.encode());
        r.setSpeed(1);
        restored.setSpeed(1);
        for (var i = 0; i < ((Rules.day + 1) * 20).ceil(); i++) {
          r.update(.05);
          restored.update(.05);
        }
        expect(restored.encode(), r.encode());
        expect(
          village.homes.fold<int>(
            0,
            (sum, id) => sum + (c.people[id]?.earned ?? 0),
          ),
          greaterThan(3000),
        );
        expect(village.homes.length, initialHomes < 6 ? initialHomes + 1 : 6);
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
      },
    );
  }
  test(
    'malformed, duplicate and orphaned frontier records fail before load',
    () {
      final r = WorldDraft(
        '202',
        EnvironmentPreset.plains,
        PlayMode.creative,
      ).createRegion();
      r.unlockParcel(EnvironmentPreset.plains);
      final text = r.encode();
      for (final field in ['parcel', 'cell', 'kind', 'claimedAt', 'village']) {
        final bad = jsonDecode(text);
        bad['frontier']['finds'][0][field] = switch (field) {
          'parcel' => 999,
          'cell' => [9999, -9999],
          'kind' => 'dungeon',
          'claimedAt' => -1,
          _ => 'site-99',
        };
        expect(
          () => SettlementRegion.decode(jsonEncode(bad)),
          throwsFormatException,
        );
      }
      final bad = jsonDecode(text);
      bad['frontier']['finds'].add(bad['frontier']['finds'][0]);
      expect(
        () => SettlementRegion.decode(jsonEncode(bad)),
        throwsFormatException,
      );
      final old = WorldDraft(
        '202',
        EnvironmentPreset.plains,
      ).createRegion().encode();
      expect(jsonDecode(old).containsKey('frontier'), isFalse);
      expect(SettlementRegion.decode(old).encode(), old);
    },
  );
  test('house colours survive relocation and live activity describes an absent resident truthfully', () {
    final r = WorldDraft('202', EnvironmentPreset.plains).createRegion(),
        c = r.capital.colony;
    paint(c, Tool.cottage, const Cell(2, 14));
    paint(c, Tool.market, const Cell(4, 16));
    final target = InteriorTarget.at(c, const Cell(2, 14))!,
        resident = c.people.values.single;
    resident
      ..arrived = true
      ..workId = c.places(Place.market).single.key
      ..activity = Activity.workTravel
      ..cell = const Cell(3, 15);
    final colour = HousingAppearance.colour(c.world.seed, target.id);
    expect(target.activity(c), contains('Walking to work · Market'));
    expect(target.whereabouts(c), contains('In town at 4, 16'));
    expect(target.occupied(c), isFalse);
    expect(
      c.session.relocate(
        evaluateMove(c.world, const Cell(2, 14), const Cell(5, 14)),
      ),
      isTrue,
    );
    c.reconcile(c.session.world);
    expect(target.location(c), const Cell(5, 14));
    expect(HousingAppearance.colour(c.world.seed, target.id), colour);
    expect(HousingAppearance.colours, contains(colour));
    expect(
      {
        for (var i = 1; i <= 8; i++)
          HousingAppearance.colour(c.world.seed, 'home-$i'),
      }.length,
      greaterThan(3),
    );
  });
}
