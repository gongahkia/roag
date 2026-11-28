import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/outdoor_animals.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/habitat_fixture.dart';
import '../test/round3_habitat_fixture.dart';
import '../test/round2_habitats_test.dart' show until, id;

void main() {
  test('write disposable native habitat browser checkpoints', () {
    final out = Directory(Platform.environment['ROUND3_OUT']!)
      ..createSync(recursive: true);
    final cases = <String, Object>{};
    for (final mode in PlayMode.values) {
      cases['build-${mode.label}'] = habitatTown(
        mode,
        populated: false,
      ).encode();
      final r = round3HabitatTown(mode), c = r.capital.colony;
      until(
        r,
        () =>
            [
              id(c, 8, 16),
              id(c, 11, 18),
              id(c, 10, 16),
              id(c, 4, 16),
            ].every((s) => c.workers(s) > 0) &&
            c.natureVisits > 0 &&
            c.natureObserved.any(
              (s) => OutdoorAnimal.round3.any((a) => a.species == s),
            ),
      );
      final available = {
        for (final key in c.world.places.keys) ...c.habitatFauna(key),
      };
      expect(available.containsAll(OutdoorAnimal.round3), isTrue);
      cases['lively-${mode.label}'] = r.encode();
      cases['available-${mode.label}'] = available.map((a) => a.label).toList();
    }
    File('${out.path}/fixtures.json').writeAsStringSync(jsonEncode(cases));
  });
}
