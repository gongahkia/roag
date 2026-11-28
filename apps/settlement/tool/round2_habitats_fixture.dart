// disposable funded maps; player saves and browser profiles are untouched.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/peoples.dart';
import 'package:roag_settlement/outdoor_animals.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/habitat_fixture.dart';
import '../test/round2_habitats_test.dart' show id, until;

void main() {
  test('write paused habitat maps after actual work and nature visits', () {
    final out = Directory(
      Platform.environment['ROUND2_OUT'] ?? '/tmp/roag-round2-habitats',
    )..createSync(recursive: true);
    final result = <String, Object>{};
    for (final mode in PlayMode.values) {
      result['build-${mode.label}'] = habitatTown(
        mode,
        populated: false,
      ).encode();
      final r = habitatTown(mode), c = r.capital.colony;
      until(
        r,
        () =>
            c.workers(id(c, 8, 16)) > 0 &&
            c.workers(id(c, 10, 16)) > 0 &&
            c.workers(id(c, 6, 16)) > 0 &&
            c.natureVisits > 0,
      );
      result['lively-${mode.label}'] = r.encode();
      final homes = <String, String>{};
      for (final p in c.people.values) {
        if (PeopleKind.habitat.contains(p.peopleKind) &&
            c.world.cottages[p.homeId]!.x <= 17) {
          homes.putIfAbsent(p.peopleKind.label, () => p.homeId);
        }
      }
      expect(homes, hasLength(8));
      result['people-${mode.label}'] = homes;
      // capture at least one genuine worker outside, retaining the live paused checkpoint.
      expect(
        c.people.values.any((p) => p.activity == Activity.working),
        isTrue,
      );
      final poses = [
        for (final e in c.world.places.entries)
          for (final a in c.habitatFauna(e.key))
            if (a.pose(
                  world: c.world,
                  home: e.value,
                  approach: c.placeAccess(e.key)!,
                  id: e.key,
                  clock: c.clock,
                  greeting: c.occupancy(e.key) > 0,
                ) !=
                null)
              a.species,
      ];
      result['visible-${mode.label}'] = poses;
      expect(poses, isNotEmpty);
      expect(
        OutdoorAnimal.habitat.toSet().difference(OutdoorAnimal.round3.toSet()),
        hasLength(9),
      );
      until(
        r,
        () =>
            c.phase == 'Night' &&
            homes.values.every(
              (home) => InteriorTarget(InteriorKind.house, home).occupied(c),
            ),
      );
      result['night-${mode.label}'] = r.encode();
    }
    File('${out.path}/fixtures.json').writeAsStringSync(jsonEncode(result));
  });
}
