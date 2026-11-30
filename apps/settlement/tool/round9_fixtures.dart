// authored disposable worlds; the lineup is a visual test, not an arrival-rate benchmark.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/frontier_life_art.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/peoples.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/habitat_fixture.dart';
import '../test/colony_test.dart' show paint;

void main() {
  test('export Round 9 world, survey and resident fixtures', () {
    final out = Directory(Platform.environment['ROUND9_OUT']!)
      ..createSync(recursive: true);
    final fixtures = <String, Object>{};
    for (final mode in PlayMode.values) {
      final r = habitatTown(mode), c = r.active.colony;
      r.journeyVersion = 1;
      r.setSpeed(0);
      paint(c, Tool.inn, const Cell(20, 16));
      paint(c, Tool.tailor, const Cell(22, 16));
      paint(c, Tool.path, const Cell(26, 15), const Cell(31, 15));
      var forest = c.world;
      for (var x = 27; x <= 31; x++) {
        forest = forest.replace(
          Cell(x, 17),
          const Lot(terrain: Terrain.forest, scenery: Scenery.oak),
        );
      }
      c.session.world = forest;
      c.reconcile(forest);
      paint(c, Tool.lumberCamp, const Cell(28, 16));
      paint(c, Tool.path, const Cell(32, 15), const Cell(32, 10));
      paint(c, Tool.path, const Cell(32, 10), const Cell(33, 10));
      paint(c, Tool.inn, const Cell(34, 10));
      paint(c, Tool.path, const Cell(32, 15), const Cell(32, 18));
      paint(c, Tool.path, const Cell(32, 18), const Cell(33, 18));
      paint(c, Tool.reedGarden, const Cell(34, 18));
      paint(c, Tool.flowerBed, const Cell(17, 13));
      final kinds = PeopleKind.journey;
      for (var i = 0; i < kinds.length; i++) {
        final resident = c.people.values.elementAt(i);
        resident.peopleKind = kinds[i];
        resident.bodyId = kinds[i].body(resident.homeId);
        resident.name = kinds[i].newName(resident.homeId);
      }
      r.active.stage = DevelopmentStage.village;
      expect(r.unlockParcel(EnvironmentPreset.plains), isTrue);
      final owner = c.world.at(const Cell(2, 11)).cottageId!;
      final room = r.active.rooms;
      for (final kind in [
        'life-r21-c012',
        'regional-column-0',
        'living-vines',
        'camp-canopy',
      ]) {
        expect(room.commission(c.world, owner, kind), isTrue);
      }
      // the first three use Carpenter, and the enclosure uses Tailor; completion is tested separately with actual work.
      expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
      fixtures[mode.label] = {'world': r.encode(), 'owner': owner};
      File('${out.path}/${mode.name}.json').writeAsStringSync(r.encode());
    }
    File('${out.path}/fixtures.json').writeAsStringSync(jsonEncode(fixtures));
    File('${out.path}/surveys.json').writeAsStringSync(
      jsonEncode({
        for (final kind in FrontierKind.values)
          kind.name: [
            for (final e in FrontierLifeArt.survey(kind, 202, 'test').entries)
              {
                'cell': [e.key.x, e.key.y],
                'sprite': e.value,
              },
          ],
      }),
    );
  });
}
