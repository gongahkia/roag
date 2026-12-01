import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/appearance.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/work_appearance.dart';
import 'package:roag_settlement/world_creation.dart';

import 'habitat_fixture.dart';

Landscape workplace(Place place) => Landscape(202, 10, 8, [
  for (var y = 0; y < 8; y++)
    for (var x = 0; x < 10; x++)
      Lot(
        path: y == 4,
        place: x == 3 && y == 3 ? place : null,
        placeId: x == 3 && y == 3 ? 'job' : null,
      ),
]);
Resident worker() => Resident('worker-0', const Cell(3, 4), Activity.working)
  ..bodyId = 'plain-v1'
  ..arrived = true
  ..workId = 'job'
  ..destination = 'job';

void main() {
  test(
    'selected work crops, palettes, mirrors and appended atlas slots agree',
    () {
      final manifest = jsonDecode(
        File('assets/manifest.json').readAsStringSync(),
      );
      expect(manifest['work_poses']['order'], WorkAppearance.poses);
      final atlas = manifest['culture_atlas']['frames'] as List;
      expect(
        atlas.length,
        (Appearance.renderBodies.length +
                WorkAppearance.poses.length +
                Appearance.frontierBodies.length +
                Appearance.regionalBodies.length) *
            8,
      );
      for (var i = 0; i < WorkAppearance.poses.length; i++) {
        for (var palette = 0; palette < 4; palette++) {
          final sprite =
              '${WorkAppearance.poses[i]}-${Appearance.palettes[palette]}';
          final frame = manifest['frames'][sprite];
          expect(frame['rect'], [
            1 + manifest['work_poses']['columns'][i] * 13,
            1,
            12,
            12,
          ]);
          expect(frame['body'], 'plain-v1');
          for (var mirror = 0; mirror < 2; mirror++) {
            final index =
                (Appearance.renderBodies.length + i) * 8 + palette * 2 + mirror;
            final entry = atlas[index];
            expect(entry['body'], WorkAppearance.poses[i]);
            expect(entry['palette'], Appearance.palettes[palette]);
            expect(entry['mirrored'], mirror == 1);
            expect(entry['rect'], [
              index % 8 * 52,
              (index ~/ 8 + 1) * 52,
              52,
              52,
            ]);
          }
        }
      }
    },
  );
  test('every role uses only the working plain resident and preserves palette and identity', () {
    for (final e in WorkAppearance.workplaces.entries) {
      final world = workplace(e.key), person = worker();
      final before = (
        person.name,
        person.bodyId,
        person.homeId,
        person.trait,
        person.palette,
      );
      expect(WorkAppearance.index(person, world), e.value);
      for (var p = 0; p < 4; p++) {
        person.palette = p;
        expect(
          WorkAppearance.sprite(person, world),
          '${WorkAppearance.poses[e.value]}-${Appearance.palettes[p]}',
        );
      }
      person.palette = before.$5;
      expect((
        person.name,
        person.bodyId,
        person.homeId,
        person.trait,
        person.palette,
      ), before);
      for (final body in Appearance.renderBodies.where(
        (b) => b != 'plain-v1',
      )) {
        person.bodyId = body;
        expect(WorkAppearance.index(person, world), isNull);
        expect(
          WorkAppearance.sprite(person, world),
          Appearance.sprite(body, person.palette),
        );
      }
    }
  });
  test('travel, absence, shelter, wrong destination, disconnection and missing work cannot show tools', () {
    final world = workplace(Place.carpenter);
    for (final activity in Activity.values.where(
      (a) => a != Activity.working,
    )) {
      final p = worker()..activity = activity;
      expect(WorkAppearance.index(p, world), isNull);
    }
    for (final change in <void Function(Resident)>[
      (p) => p.active = false,
      (p) => p.arrived = false,
      (p) => p.sheltered = true,
      (p) => p.destination = null,
      (p) => p.workId = null,
      (p) => p.cell = const Cell(5, 4),
      (p) => p.route.add(const Cell(4, 4)),
      (p) => p.ferryRide = 'boat',
    ]) {
      final p = worker();
      change(p);
      expect(WorkAppearance.index(p, world), isNull);
    }
    expect(
      WorkAppearance.index(
        worker(),
        world.replace(const Cell(0, 4), const Lot()),
      ),
      isNull,
    );
    expect(
      WorkAppearance.index(
        worker(),
        world.replace(const Cell(3, 3), const Lot()),
      ),
      isNull,
    );
    expect(WorkAppearance.index(worker(), workplace(Place.market)), isNull);
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} appearance projection preserves save and matched continuation',
      () {
        final region = habitatTown(mode);
        region.setSpeed(1);
        for (var i = 0; i < 600; i++) {
          region.update(.05);
        }
        final copy = SettlementRegion.decode(region.encode()),
            c = region.capital.colony;
        for (var i = 0; i < 200; i++) {
          final before = region.encode();
          for (final p in c.people.values) {
            WorkAppearance.sprite(p, c.world);
            WorkAppearance.label(p, c.world);
          }
          expect(region.encode(), before);
          region.update(.05);
          copy.update(.05);
        }
        expect(region.encode(), copy.encode());
        expect(
          SettlementRegion.decode(region.encode()).encode(),
          region.encode(),
        );
      },
    );
  }
}
