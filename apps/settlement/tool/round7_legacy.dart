// authored Round 6 fixture continuations; no private browser or save access.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';

void main() {
  test('record complete Round 6 mine and textile continuations', () {
    final input =
            Platform.environment['ROUND6_INPUT'] ??
            '/var/tmp/roag-round6/browser/fixtures.json',
        out = Directory(Platform.environment['ROUND7_LEGACY_OUT']!)
          ..createSync(recursive: true),
        fixtures = jsonDecode(File(input).readAsStringSync());
    for (final mode in ['Survival', 'Creative']) {
      for (final kind in ['mine', 'textile']) {
        final r = SettlementRegion.decode(fixtures[mode][kind]);
        r.setSpeed(1);
        for (var tick = 1; tick <= 1200; tick++) {
          r.update(.05);
          if (r.pendingDiscovery case final offer?) {
            expect(
              r.chooseDiscovery(offer.milestone, offer.choices.first.id),
              isTrue,
            );
          }
          if (tick == 400 || tick == 1200) {
            File('${out.path}/$mode-$kind-$tick.json')
                .writeAsStringSync(r.encode());
          }
        }
      }
    }
  });
}
