// complete authored Round 7 continuations; never reads private player saves.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';

void main() {
  test('record complete water, furnishing and journey continuations', () {
    final fixtures = jsonDecode(
      File(Platform.environment['ROUND8_INPUT']!).readAsStringSync(),
    );
    final out = Directory(Platform.environment['ROUND8_REPLAY_OUT']!)
      ..createSync(recursive: true);
    for (final mode in ['Survival', 'Creative']) {
      for (final kind in ['water', 'room', 'journey']) {
        final region = SettlementRegion.decode(fixtures[mode][kind]);
        region.setSpeed(1);
        for (var tick = 1; tick <= 4000; tick++) {
          region.update(.05);
          if (region.pendingDiscovery case final offer?) {
            expect(
              region.chooseDiscovery(offer.milestone, offer.choices.first.id),
              isTrue,
            );
          }
          if (tick == 800 || tick == 4000) {
            File('${out.path}/$mode-$kind-$tick.json')
                .writeAsStringSync(region.encode());
          }
        }
      }
    }
  });
}
