// authored input scripts for new paid work, communities and real ferry journeys.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/region.dart';

void main() {
  test('capture full authoritative Round 8 continuations', () {
    final fixtures = jsonDecode(
      File('${Platform.environment['ROUND8_OUT']}/fixtures.json')
          .readAsStringSync(),
    );
    final out = Directory(Platform.environment['ROUND8_REPLAY_OUT']!)
      ..createSync(recursive: true);
    for (final mode in ['Survival', 'Creative']) {
      for (final kind in [
        'crafts',
        'ruins',
        'gates',
        'sunlands',
        'emberlands',
        'tidalIsles',
        'islesFerry',
      ]) {
        final r = SettlementRegion.decode(fixtures[mode][kind]);
        if (kind == 'ruins') {
          expect(
            r.conserveRuin(
              r.localFinds.firstWhere((f) => f.kind == FrontierKind.ruins),
            ),
            isTrue,
          );
        }
        if (kind == 'gates') {
          expect(
            r.active.colony.toggleGate(
              r.active.colony.gates.keys.firstOrNull ??
                  r.active.colony.world.places.keys.firstWhere(
                    (id) => id.startsWith('wideFrontierGate-'),
                  ),
            ),
            isTrue,
          );
        }
        r.setSpeed(1);
        for (var i = 1; i <= 3000; i++) {
          r.update(.05);
          if (r.pendingDiscovery case final offer?) {
            expect(
              r.chooseDiscovery(offer.milestone, offer.choices.first.id),
              isTrue,
            );
          }
          if (i == 500 || i == 3000) {
            File('${out.path}/$mode-$kind-$i.json')
                .writeAsStringSync(r.encode());
          }
        }
      }
    }
  });
}
