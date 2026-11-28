import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'local_development_fixture.dart';

import 'colony_test.dart' show paint, ordinaryClimate;

void main() {
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} pays once, preserves identities and resumes expanded saves',
      () {
        final r = WorldDraft(
          '202',
          EnvironmentPreset.plains,
          mode,
        ).createRegion();
        if (mode == PlayMode.survival) {
          expect(r.unlockParcel(EnvironmentPreset.woodlands), isFalse);
          r.capital.stage = DevelopmentStage.village;
          developLocally(r);
        }
        final c = r.capital.colony;
        paint(c, Tool.cottage, const Cell(2, 14));
        final before = c.world,
            identity = before.at(const Cell(2, 14)).cottageId;
        final money = c.session.money, snapshot = r.snapshot();
        expect(r.unlockParcel(EnvironmentPreset.woodlands), isTrue);
        expect(c.world.width, 56);
        expect(c.world.height, 30);
        expect(c.world.arrival, before.arrival);
        for (final cell in before.cells) {
          expect(c.world.at(cell), before.at(cell));
        }
        expect(
          c.session.money,
          money - (mode == PlayMode.survival ? 40000 : 0),
        );
        expect(c.people.containsKey(identity), isTrue);
        expect(
          c.world.biomeAt(const Cell(41, 15)),
          EnvironmentPreset.woodlands,
        );
        expect(r.persist(snapshot, (_) => fail('stale write')), isFalse);
        final saved = r.encode();
        expect(r.unlockParcel(EnvironmentPreset.caverns), isFalse);
        expect(r.encode(), saved);
        final restored = SettlementRegion.decode(saved);
        expect(restored.encode(), saved);
        r.setSpeed(1);
        restored.setSpeed(1);
        for (var i = 0; i < 200; i++) {
          r.update(.05);
          restored.update(.05);
        }
        expect(restored.encode(), r.encode());
      },
    );
  }
  test('legacy saves round trip and corrupt parcel metadata is rejected', () {
    final r = WorldDraft('202', EnvironmentPreset.plains).createRegion(),
        legacy = WorldDraft(
          '202',
          EnvironmentPreset.plains,
        ).createRegion().encode();
    expect(SettlementRegion.decode(legacy).encode(), legacy);
    r.capital.stage = DevelopmentStage.village;
    developLocally(r);
    expect(r.unlockParcel(EnvironmentPreset.wetlands), isTrue);
    for (final field in ['start', 'width', 'biome', 'top']) {
      final bad = jsonDecode(r.encode()) as Map;
      bad['towns'][0]['colony']['expansion']['parcels'][0][field] =
          field == 'biome' ? 'caverns' : 999;
      expect(
        () => SettlementRegion.decode(jsonEncode(bad)),
        throwsFormatException,
      );
    }
    final bad = jsonDecode(r.encode()) as Map;
    bad['towns'][0]['colony'].remove('expansion');
    expect(
      () => SettlementRegion.decode(jsonEncode(bad)),
      throwsFormatException,
    );
  });
  test('funds, discovery locks and staged strokes reject atomically', () {
    final r = WorldDraft('202', EnvironmentPreset.plains).createRegion();
    r.capital.stage = DevelopmentStage.village;
    developLocally(r);
    for (final biome in [EnvironmentPreset.tundra, EnvironmentPreset.caverns]) {
      final before = r.encode();
      expect(r.unlockParcel(biome), isFalse);
      expect(r.encode(), before);
    }
    r.capital.colony.session.money = 39999;
    final before = r.encode();
    expect(r.unlockParcel(EnvironmentPreset.woodlands), isFalse);
    expect(r.encode(), before);
    r.capital.colony.session.money = 40000;
    r.capital.colony.session.beginStroke(Tool.path, const Cell(8, 15));
    expect(r.unlockParcel(EnvironmentPreset.woodlands), isFalse);
    r.capital.colony.session.cancelStroke();
    expect(r.unlockParcel(EnvironmentPreset.woodlands), isTrue);
    expect(r.capital.colony.session.money, 0);
  });
  test('Undo and Redo preserve purchased terrain and spending', () {
    final r = WorldDraft('202', EnvironmentPreset.plains).createRegion();
    r.capital.stage = DevelopmentStage.village;
    developLocally(r);
    final c = r.capital.colony;
    paint(c, Tool.cottage, const Cell(2, 14));
    expect(c.session.undo(), isTrue);
    final money = c.session.money;
    expect(r.unlockParcel(EnvironmentPreset.woodlands), isTrue);
    final land = c.world.at(const Cell(45, 15));
    expect(c.session.redo(), isTrue);
    c.reconcile(c.session.world);
    expect(c.world.at(const Cell(2, 14)).cottageId, isNotNull);
    expect(c.world.width, 56);
    expect(c.world.parcel, isNotNull);
    expect(c.world.at(const Cell(45, 15)), land);
    expect(c.session.money, money - 45000);
    expect(c.session.undo(), isTrue);
    c.reconcile(c.session.world);
    expect(c.world.at(const Cell(2, 14)).cottageId, isNull);
    expect(c.world.width, 56);
    expect(c.session.money, money - 40000);
    expect(c.world.at(const Cell(45, 15)), land);
  });
  test('roads, houses and productive travel cross the original boundary', () {
    final r = SettlementRegion.fromColony(
      Colony(LandscapeSession(Landscape.create())),
      progression: ProgressionMode.freeBuild,
    );
    final c = ordinaryClimate(r.capital.colony);
    expect(r.unlockParcel(EnvironmentPreset.wetlands), isTrue);
    for (var x = 8; x <= 45; x++) {
      final cell = Cell(x, 15), lot = c.world.at(Cell(x, 15));
      if (lot.terrain == Terrain.forest ||
          lot.terrain == Terrain.marsh ||
          lot.scenery == Scenery.oak) {
        paint(c, Tool.clear, cell);
      }
      paint(c, Tool.path, cell);
    }
    const home = Cell(39, 14), work = Cell(42, 16);
    for (final cell in [home, work]) {
      final lot = c.world.at(cell);
      if (lot.terrain == Terrain.forest ||
          lot.terrain == Terrain.marsh ||
          lot.scenery == Scenery.oak) {
        paint(c, Tool.clear, cell);
      }
    }
    paint(c, Tool.cottage, home);
    paint(c, Tool.garden, work);
    r.setSpeed(1);
    for (var i = 0; i < 1400; i++) {
      r.update(.05);
    }
    expect(c.world.activePaths, contains(const Cell(45, 15)));
    expect(c.people[c.world.at(home).cottageId]!.workedSeconds, greaterThan(0));
    expect(c.workEarned, greaterThan(0));
    c.session.world = c.world.replace(
      const Cell(42, 17),
      const Lot(terrain: Terrain.marsh),
    );
    c.reconcile(c.session.world);
    c.incidentMode = IncidentMode.standard;
    expect(
      c.startIncident(
        IncidentKind.wildlife,
        target: c.world.at(work).placeId,
        fixture: true,
      ),
      isTrue,
    );
    expect(c.incident!.animal!.bodyId, 'marsh-snake-body-v1');
    final save = r.encode();
    expect(SettlementRegion.decode(save).encode(), save);
    paint(c, Tool.remove, work);
    final removed = r.encode();
    expect(SettlementRegion.decode(removed).encode(), removed);
  });
  test(
    'seeded parcels vary, match edges and reserve buildable interior access',
    () {
      for (var seed = 1; seed <= 40; seed++) {
        final world = WorldDraft(
          '$seed',
          EnvironmentPreset.plains,
        ).createRegion().capital.colony.world;
        for (final biome in LandParcel.biomes) {
          final a = ParcelTerrain.generate(world, biome),
              b = ParcelTerrain.generate(world, biome);
          expect(
            a.map((l) => l.toJson(null)).toList(),
            b.map((l) => l.toJson(null)).toList(),
          );
          for (var y = 0; y < 30; y++) {
            expect(a[y * 16].terrain, world.at(Cell(39, y)).terrain);
          }
          for (var x = 2; x < 16; x++) {
            expect(a[15 * 16 + x].terrain, Terrain.ground);
          }
          final expanded = world.appendParcel(LandParcel(40, biome), a);
          expect(
            Landscape.decode(expanded.encode()).encode(),
            expanded.encode(),
          );
        }
      }
    },
  );
}
