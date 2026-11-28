import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/habitat_fixture.dart';

void main() {
  test('record legacy habitat outcomes without new planting tools', () {
    final out = Directory(Platform.environment['ROUND3_LEGACY_OUT']!)
      ..createSync(recursive: true);
    for (final mode in PlayMode.values) {
      final r = habitatTown(mode);
      r.setSpeed(1);
      for (var i = 0; i < 1200; i++) {
        r.update(.05);
      }
      r.setSpeed(0);
      File('${out.path}/${mode.name}.json').writeAsStringSync(r.encode());
    }
  });
}
