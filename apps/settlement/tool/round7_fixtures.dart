// owned disposable fixtures; no player profile or save is opened.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/waterworks_test.dart' show waterTown;
import '../test/room_furnishings_test.dart' show furnishingTown;
import '../test/field_journal_test.dart' show scholarshipTown;

void main() {
  test('export three Round 7 two-mode fixtures', () {
    final out = Directory(
          Platform.environment['ROUND7_OUT'] ??
              '/var/tmp/roag-round7-implementation/browser',
        )..createSync(recursive: true),
        fixtures = <String, Object>{};
    for (final mode in PlayMode.values) {
      final water = waterTown(mode),
          room = furnishingTown(mode),
          journey = scholarshipTown(mode),
          c = room.capital.colony,
          owner = c.world.cottages.keys.first,
          s = room.capital.rooms;
      for (final kind in ['long-table', 'parquet', 'brick-2']) {
        expect(s.commission(c.world, owner, kind), isTrue);
      }
      room.setSpeed(1);
      for (var i = 0; i < 16000 && s.pending != null; i++) {
        room.update(.05);
      }
      expect(s.pending, isNull);
      expect(s.emptyRoom(c.world, owner, true), isTrue);
      expect(
        s.place(c.world, owner, s.orders.first.id, const Cell(2, 2)),
        isTrue,
      );
      for (final o in s.orders.skip(1)) {
        expect(s.place(c.world, owner, o.id, const Cell(1, 1)), isTrue);
      }
      for (final r in [water, room, journey]) {
        r.setSpeed(0);
      }
      fixtures[mode.label] = {
        'water': water.encode(),
        'room': room.encode(),
        'journey': journey.encode(),
        'archive': [
          (journey.capital.colony.places(Place.archive).single.value.x),
          (journey.capital.colony.places(Place.archive).single.value.y),
        ],
        'roomOwner': owner,
      };
      final plan = InteriorPlan.forTarget(
        InteriorTarget(InteriorKind.house, owner),
        c,
      );
      expect(plan.objects.length, 3);
    }
    File('${out.path}/fixtures.json').writeAsStringSync(jsonEncode(fixtures));
  });
}
