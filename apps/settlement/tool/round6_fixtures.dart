// disposable authored worlds only; no browser/player profile is read.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/mine_logistics_test.dart' show mineTown;
import '../test/textiles_test.dart' show textileTown;

void main() {
  test('export authored Round 6 two-mode browser inputs', () {
    final out = Directory(
      Platform.environment['ROUND6_OUT'] ?? '/var/tmp/roag-round6/browser',
    )..createSync(recursive: true);
    final fixtures = <String, Object>{};
    for (final mode in PlayMode.values) {
      final mine = mineTown(mode == PlayMode.creative),
          textile = textileTown(mode);
      mine.setSpeed(0);
      textile.setSpeed(0);
      fixtures[mode.label] = {
        'mine': mine.encode(),
        'textile': textile.encode(),
      };
    }
    File('${out.path}/fixtures.json').writeAsStringSync(jsonEncode(fixtures));
  });
}
