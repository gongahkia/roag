import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/appearance.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/work_appearance.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'work_appearance_test.dart' show workplace;

void main() {
  test('all 54 selected stage stances are reachable, native and identity preserving', () {
    final ledger = jsonDecode(
      File('../../docs/world-builder/sprite-selections/round-03-plan.json')
          .readAsStringSync(),
    );
    final frames = jsonDecode(
      File('assets/manifest.json').readAsStringSync(),
    )['frames'];
    final rows = (ledger['sprites'] as List)
        .where((r) => r['slice'] == 'music-hall-stances')
        .toList();
    expect(rows, hasLength(54));
    for (final row in rows) {
      final frame = frames[row['binding']];
      expect(frame['id'], row['id']);
      expect(frame['rect'], row['rect']);
      expect(frame['render_size'], [12, 12]);
    }
    final world = workplace(Place.musicHall), seen = <int>{};
    for (var i = 0; i < 2000; i++) {
      final p = Resident('stage-$i', const Cell(3, 4), Activity.socialising)
        ..bodyId = 'plain-v1'
        ..arrived = true
        ..destination = 'job';
      final identity = (p.homeId, p.name, p.bodyId, p.palette);
      final index = WorkAppearance.index(p, world)!;
      seen.add(index);
      for (var palette = 0; palette < 4; palette++) {
        p.palette = palette;
        expect(
          WorkAppearance.sprite(p, world),
          '${WorkAppearance.poses[index]}-${Appearance.palettes[palette]}',
        );
      }
      p.palette = identity.$4;
      expect((p.homeId, p.name, p.bodyId, p.palette), identity);
      expect(WorkAppearance.index(p, world), index);
      p.activity = Activity.home;
      expect(WorkAppearance.index(p, world), isNull);
      expect(
        WorkAppearance.sprite(p, world),
        Appearance.sprite(p.bodyId, p.palette),
      );
      p.activity = Activity.socialising;
      p.bodyId = 'imp-v1';
      expect(WorkAppearance.index(p, world), isNull);
      p.bodyId = 'plain-v1';
      p.route.add(const Cell(4, 4));
      expect(WorkAppearance.index(p, world), isNull);
      p.route.clear();
      p.cell = const Cell(2, 4);
      expect(WorkAppearance.index(p, world), isNull);
      p.cell = const Cell(3, 4);
      p.arrived = false;
      expect(WorkAppearance.index(p, world), isNull);
      p.arrived = true;
      p.sheltered = true;
      expect(WorkAppearance.index(p, world), isNull);
      p.sheltered = false;
      expect(WorkAppearance.index(p, workplace(Place.market)), isNull);
    }
    expect(seen, {
      for (var i = 0; i < 54; i++) WorkAppearance.performanceStart + i,
    });
  });
  final fixtures = <String, Object>{};
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} actual music visitors project stances without changing simulation',
      () {
        final r = habitatTown(mode, populated: false), c = r.capital.colony;
        paint(c, Tool.cottage, const Cell(2, 14), const Cell(25, 14));
        for (final x in [2, 5, 8, 11]) {
          paint(c, Tool.musicHall, Cell(x, 16));
        }
        r.setSpeed(1);
        Resident? selected;
        for (var i = 0; i < 4800 && selected == null; i++) {
          r.update(.05);
          for (final p in c.people.values) {
            final pose = WorkAppearance.index(p, c.world);
            if (pose != null && pose >= WorkAppearance.performanceStart) {
              selected = p;
              break;
            }
          }
        }
        expect(selected, isNotNull);
        r.setSpeed(0);
        final p = selected!,
            cell = c.world.places[p.destination]!,
            target = InteriorTarget.at(c, cell)!;
        expect(target.attendees(c), contains(p));
        final before = r.encode(), copy = SettlementRegion.decode(r.encode());
        fixtures[mode.label] = {
          'save': before,
          'home': p.homeId,
          'name': p.name,
          'body': p.bodyId,
          'palette': p.palette,
          'sprite': WorkAppearance.sprite(p, c.world),
          'label': WorkAppearance.label(p, c.world),
          'place': 'Music Hall',
          'cell': [cell.x, cell.y],
        };
        expect(r.encode(), before);
        r.setSpeed(1);
        copy.setSpeed(1);
        for (var i = 0; i < 300; i++) {
          for (final actor in c.people.values) {
            WorkAppearance.sprite(actor, c.world);
            WorkAppearance.label(actor, c.world);
          }
          InteriorPlan.forTarget(target, c).actors(target, c);
          r.update(.05);
          copy.update(.05);
        }
        expect(r.encode(), copy.encode());
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
      },
    );
  }
  tearDownAll(() {
    final out = Platform.environment['PERFORMANCE_OUT'];
    if (out != null) {
      Directory(out).createSync(recursive: true);
      File('$out/fixtures.json').writeAsStringSync(jsonEncode(fixtures));
    }
  });
}
