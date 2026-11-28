import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';
import 'package:roag_settlement/resident_presentation.dart';
import 'package:roag_settlement/residents.dart';

import 'local_development_fixture.dart';
import 'frontier_test.dart' show roadToFind;

import 'colony_test.dart' show paint, ordinaryClimate;

void main() {
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} expands all four edges, charges rising prices and resumes',
      () {
        final r = WorldDraft(
          '202',
          EnvironmentPreset.plains,
          mode,
        ).createRegion();
        final c = ordinaryClimate(r.capital.colony);
        r.capital.stage = DevelopmentStage.village;
        developLocally(r);
        c.session.money = 1000000;
        paint(c, Tool.cottage, const Cell(2, 14));
        final original = c.world,
            home = original.at(const Cell(2, 14)).cottageId;
        for (final direction in LandDirection.values) {
          final cost = r.parcelPrice, money = c.session.money, old = c.world;
          final area = old.adjoining(direction, EnvironmentPreset.woodlands);
          expect(
            r.unlockParcel(EnvironmentPreset.woodlands, direction: direction),
            isTrue,
          );
          expect(
            c.session.money,
            money - (mode == PlayMode.creative ? 0 : cost),
          );
          for (final cell in original.cells) {
            expect(c.world.at(cell), original.at(cell));
          }
          expect(c.world.arrival, original.arrival);
          expect(c.people.containsKey(home), isTrue);
          expect(
            c.world.biomeAt(Cell(area.start, area.top)),
            EnvironmentPreset.woodlands,
          );
          final encoded = r.encode();
          expect(SettlementRegion.decode(encoded).encode(), encoded);
        }
        expect(c.world.width, 72);
        expect(c.world.height, 62);
        expect(c.world.left, -16);
        expect(c.world.top, -16);
        expect(r.parcelPrice, 203000);
        final checkpoint = SettlementRegion.decode(r.encode());
        r.setSpeed(1);
        checkpoint.setSpeed(1);
        for (var i = 0; i < 240; i++) {
          r.update(.05);
          checkpoint.update(.05);
        }
        expect(checkpoint.encode(), r.encode());
      },
    );
  }
  test(
    'old eastern parcel migrates, then accepts north and west purchases',
    () {
      final old = Landscape.create();
      final world = old.appendParcel(
        const LandParcel(40, EnvironmentPreset.woodlands),
        ParcelTerrain.generate(old, EnvironmentPreset.woodlands),
      );
      final encoded = world.encode();
      expect(Landscape.decode(encoded).encode(), encoded);
      final r = SettlementRegion.fromColony(
        Colony(LandscapeSession(world)),
        progression: ProgressionMode.freeBuild,
      );
      expect(
        r.unlockParcel(
          EnvironmentPreset.plains,
          direction: LandDirection.north,
        ),
        isTrue,
      );
      expect(
        r.unlockParcel(
          EnvironmentPreset.wetlands,
          direction: LandDirection.west,
        ),
        isTrue,
      );
      expect(r.capital.colony.world.parcels.length, 3);
      final save = r.encode();
      expect(SettlementRegion.decode(save).encode(), save);
    },
  );
  test('all purchase orders form valid non-overlapping saved rectangles', () {
    for (final a in LandDirection.values) {
      for (final b in LandDirection.values.where((d) => d != a)) {
        final r = WorldDraft(
          '53',
          EnvironmentPreset.plains,
          PlayMode.creative,
        ).createRegion();
        for (final side in [
          a,
          b,
          ...LandDirection.values.where((d) => d != a && d != b),
        ]) {
          final before = r.capital.colony.world;
          expect(
            r.unlockParcel(EnvironmentPreset.wetlands, direction: side),
            isTrue,
          );
          final after = r.capital.colony.world;
          for (final c in before.cells) {
            expect(after.at(c), before.at(c));
          }
        }
        final saved = r.encode();
        expect(SettlementRegion.decode(saved).encode(), saved);
      }
    }
  });
  test('north and west residents travel, work, reload and retain identity through Undo', () {
    final r = SettlementRegion.fromColony(
      Colony(LandscapeSession(Landscape.create())),
      progression: ProgressionMode.freeBuild,
    );
    final c = ordinaryClimate(r.capital.colony);
    expect(
      r.unlockParcel(EnvironmentPreset.plains, direction: LandDirection.west),
      isTrue,
    );
    expect(
      r.unlockParcel(EnvironmentPreset.plains, direction: LandDirection.north),
      isTrue,
    );
    // route around the discovered villages while crossing both signed boundaries.
    final targets =
        c.world.cells
            .where(
              (cell) =>
                  cell.x < -1 &&
                  cell.y < -1 &&
                  !c.world.occupied(cell) &&
                  cell.neighbours.every(
                    (n) => c.world.contains(n) && !c.world.occupied(n),
                  ),
            )
            .toList()
          ..sort(
            (a, b) => ((a.x + 10).abs() + (a.y + 3).abs()).compareTo(
              (b.x + 10).abs() + (b.y + 3).abs(),
            ),
          );
    final target = targets.first;
    roadToFind(
      r,
      FrontierFind(r.activeId, 1, target, FrontierKind.treasure),
      prepareTerrain: true,
    );
    final plots = target.neighbours
        .where((cell) => !c.world.occupied(cell))
        .take(2)
        .toList();
    final home = plots[0], work = plots[1];
    for (final cell in plots) {
      c.session.world = c.world.replace(cell, const Lot());
      c.reconcile(c.session.world);
    }
    paint(c, Tool.cottage, home);
    paint(c, Tool.garden, work);
    final id = c.world.at(home).cottageId;
    r.setSpeed(1);
    var visitedNorthwest = false;
    for (var i = 0; i < 1800; i++) {
      r.update(.05);
      visitedNorthwest |= c.people[id]!.x < 0 && c.people[id]!.y < 0;
    }
    expect(c.people[id]!.workedSeconds, greaterThan(0));
    expect(visitedNorthwest, isTrue);
    final snapshot = r.encode();
    expect(SettlementRegion.decode(snapshot).encode(), snapshot);
    expect(c.session.undo(), isTrue);
    c.reconcile(c.session.world);
    expect(c.world.left, -16);
    expect(c.world.top, -16);
    expect(c.session.redo(), isTrue);
    c.reconcile(c.session.world);
    expect(c.world.at(home).cottageId, id);
  });
  test(
    'bounds, corruption and unaffordable purchases reject without spending',
    () {
      final r = WorldDraft(
        '17',
        EnvironmentPreset.plains,
        PlayMode.creative,
      ).createRegion();
      for (var i = 0; i < 5; i++) {
        expect(
          r.unlockParcel(
            EnvironmentPreset.plains,
            direction: LandDirection.west,
          ),
          isTrue,
        );
      }
      final before = r.encode();
      expect(
        r.unlockParcel(EnvironmentPreset.plains, direction: LandDirection.west),
        isFalse,
      );
      expect(r.encode(), before);
      expect(
        r.unlockParcel(
          EnvironmentPreset.plains,
          direction: LandDirection.north,
        ),
        isTrue,
      );
      r.capital.camera = [-1180, -410, 2];
      final good = r.encode();
      expect(SettlementRegion.decode(good).encode(), good);
      for (final field in ['start', 'top', 'width', 'height', 'direction']) {
        final bad = jsonDecode(good);
        bad['towns'][0]['colony']['expansion']['parcels'][1][field] =
            field == 'direction' ? 'north' : 999;
        expect(
          () => SettlementRegion.decode(jsonEncode(bad)),
          throwsFormatException,
        );
      }
      final survival = WorldDraft(
        '17',
        EnvironmentPreset.plains,
      ).createRegion();
      survival.capital.stage = DevelopmentStage.village;
      developLocally(survival);
      expect(survival.unlockParcel(EnvironmentPreset.plains), isTrue);
      survival.capital.colony.session.money = 59999;
      final checkpoint = survival.encode();
      expect(
        survival.unlockParcel(
          EnvironmentPreset.plains,
          direction: LandDirection.north,
        ),
        isFalse,
      );
      expect(survival.encode(), checkpoint);
    },
  );
  test('sleep indicators require an arrived resident resting inside their own house', () {
    final c = ordinaryClimate(Colony(LandscapeSession(Landscape.create())));
    paint(c, Tool.cottage, const Cell(2, 14));
    final r = c.people.values.single;
    r
      ..arrived = true
      ..cell = const Cell(2, 15)
      ..activity = Activity.resting
      ..route.clear();
    expect(ResidentPresentation.sleeping(r, c.world), isTrue);
    r.activity = Activity.home;
    expect(ResidentPresentation.sleeping(r, c.world), isFalse);
    r.activity = Activity.resting;
    r.cell = const Cell(5, 15);
    expect(ResidentPresentation.sleeping(r, c.world), isFalse);
    r.cell = const Cell(2, 15);
    r.arrived = false;
    expect(ResidentPresentation.sleeping(r, c.world), isFalse);
  });
}
