import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/world_creation.dart';

void main() {
  test('record matched expanded worlds and their existing frontier finds', () {
    final out = Directory(Platform.environment['LANDMARK_LEGACY_OUT']!)
      ..createSync(recursive: true);
    for (final seed in ['202', '302']) {
      final r = WorldDraft(
        seed,
        EnvironmentPreset.plains,
        PlayMode.creative,
      ).createRegion();
      expect(r.unlockParcel(EnvironmentPreset.plains), isTrue);
      expect(r.unlockParcel(EnvironmentPreset.woodlands), isTrue);
      r.setSpeed(1);
      for (var i = 0; i < 200; i++) {
        r.update(.05);
      }
      r.setSpeed(0);
      File('${out.path}/$seed.json').writeAsStringSync(r.encode());
    }
  });
}
