import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/colony_test.dart' show paint;
import '../test/habitat_fixture.dart';

void main() {
  test('write disposable landmark construction fixtures', () {
    final out = Directory(Platform.environment['LANDMARKS_OUT']!)
          ..createSync(recursive: true),
        result = <String, Object>{};
    for (final mode in PlayMode.values) {
      final r = habitatTown(mode, populated: false);
      paint(
        r.capital.colony,
        Tool.cottage,
        const Cell(2, 14),
        const Cell(7, 14),
      );
      result[mode.label] = r.encode();
    }
    File('${out.path}/fixtures.json').writeAsStringSync(jsonEncode(result));
  });
}
