import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/work_appearance.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/colony_test.dart' show paint;
import '../test/habitat_fixture.dart';

void main() {
  test(
    'write real working and travelling people with their saved identities',
    () {
      final out = Directory(Platform.environment['WORK_POSES_OUT']!)
        ..createSync(recursive: true);
      final result = <String, Object>{};
      for (final mode in PlayMode.values) {
        final r = habitatTown(mode, populated: false), c = r.capital.colony;
        // Create the ordinary residents before adding specialist attractions.
        paint(c, Tool.cottage, const Cell(2, 11), const Cell(25, 11));
        paint(c, Tool.cottage, const Cell(2, 14), const Cell(25, 14));
        for (final x in [2, 5, 8, 11, 14, 17]) {
          paint(c, Tool.carpenter, Cell(x, 16));
        }
        paint(c, Tool.inn, const Cell(20, 16));
        paint(c, Tool.garden, const Cell(22, 16));
        r.setSpeed(1);
        String? selected;
        for (var i = 0; i < 2400 && selected == null; i++) {
          r.update(.05);
          for (final p in c.people.values) {
            if (WorkAppearance.index(p, c.world) != null &&
                c.world.places[p.workId]!.x <= 17) {
              selected = p.homeId;
              break;
            }
          }
        }
        expect(selected, isNotNull);
        r.setSpeed(0);
        final person = c.people[selected]!,
            target = InteriorTarget.at(c, c.world.places[person.workId]!)!;
        expect(target.attendees(c), contains(person));
        final cell = target.location(c)!;
        result[mode.label] = {
          'save': r.encode(),
          'home': person.homeId,
          'name': person.name,
          'body': person.bodyId,
          'palette': person.palette,
          'sprite': WorkAppearance.sprite(person, c.world),
          'label': WorkAppearance.label(person, c.world),
          'place': c.kind(person.workId)!.label,
          'cell': [cell.x, cell.y],
        };
      }
      File('${out.path}/fixtures.json').writeAsStringSync(jsonEncode(result));
    },
  );
}
