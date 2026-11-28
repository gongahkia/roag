import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/world_creation.dart';
import 'package:roag_settlement/work_appearance.dart';

import '../test/colony_test.dart' show paint;
import '../test/habitat_fixture.dart';

void main() {
  test('write funded craft construction fixtures without altering resident identities', () {
    final out = Directory(Platform.environment['CRAFT_STALLS_OUT']!)
      ..createSync(recursive: true);
    final result = <String, Object>{};
    for (final mode in PlayMode.values) {
      final r = habitatTown(mode, populated: false), c = r.capital.colony;
      paint(c, Tool.cottage, const Cell(2, 14), const Cell(7, 14));
      result[mode.label] = r.encode();
      for (final (tool, x) in [
        (Tool.leatherStall, 2),
        (Tool.leatherStall, 11),
        (Tool.leatherStall, 14),
        (Tool.leatherStall, 17),
        (Tool.potteryStall, 5),
        (Tool.toolStall, 8),
      ]) {
        paint(c, tool, Cell(x, 16));
      }
      r.setSpeed(1);
      var blade = false;
      for (var i = 0; i < 2400 && !blade; i++) {
        r.update(.05);
        blade = c.people.values.any(
          (p) => WorkAppearance.index(p, c.world) == 10,
        );
      }
      expect(
        blade,
        isTrue,
        reason: c.people.values
            .map(
              (p) =>
                  '${p.homeId}:${p.bodyId}:${c.kind(p.workId)}:${p.activity}',
            )
            .join(' | '),
      );
    }
    File('${out.path}/fixtures.json').writeAsStringSync(jsonEncode(result));
  });
}
