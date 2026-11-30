import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';

void main() {
  test('capture complete maximum-map authoritative continuations', () {
    final input = Platform.environment['EXPANDED_PROFILE_OUT']!;
    final reference = Platform.environment['MAX_REPLAY_REFERENCE'];
    final out = Directory(Platform.environment['MAX_REPLAY_OUT']!)
      ..createSync(recursive: true);
    for (final name in ['generated-max', 'dense-initial', 'dense-max']) {
      final r = SettlementRegion.decode(
        File('$input/$name.json').readAsStringSync(),
      )..setSpeed(1);
      for (var tick = 0; tick <= 800; tick++) {
        if (tick % 100 == 0) {
          final text = r.encode(), filename = '$name-$tick.json';
          File('${out.path}/$filename').writeAsStringSync(text);
          if (reference != null) {
            expect(
              text,
              File('$reference/$filename').readAsStringSync(),
              reason: 'complete authoritative checkpoint $filename',
            );
          }
        }
        if (tick < 800) r.update(.05);
      }
      final restored = SettlementRegion.decode(r.encode());
      for (var i = 0; i < 20; i++) {
        r.update(.05);
        restored.update(.05);
      }
      expect(restored.encode(), r.encode());
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
