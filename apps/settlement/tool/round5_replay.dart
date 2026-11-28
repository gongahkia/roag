// authored public fixtures only; no player profile is read by this tool.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';

void main() {
  test(
    'record complete supplied-service and outpost authoritative checkpoints',
    () {
      final input = Platform.environment['ROUND5_FIXTURE_ROOT']!,
          out = Directory(Platform.environment['ROUND5_REPLAY_OUT']!)
            ..createSync(recursive: true);
      for (final (folder, field) in [
        ('food', 'active'),
        ('specialists', 'combined'),
        ('frontier', 'active'),
      ]) {
        final fixtures = jsonDecode(
          File('$input/$folder/fixtures.json').readAsStringSync(),
        );
        for (final mode in ['Survival', 'Creative']) {
          final r = SettlementRegion.decode(fixtures[mode][field]);
          r.setSpeed(1);
          SettlementRegion? copy;
          for (var i = 0; i < 1200; i++) {
            r.update(.05);
            copy?.update(.05);
            if (r.pendingDiscovery != null) {
              final offer = r.pendingDiscovery!;
              expect(
                r.chooseDiscovery(offer.milestone, offer.choices.first.id),
                isTrue,
              );
              if (copy != null) {
                expect(
                  copy.chooseDiscovery(offer.milestone, offer.choices.first.id),
                  isTrue,
                );
              }
            }
            if (i == 399) {
              final text = r.encode();
              copy = SettlementRegion.decode(text);
              expect(copy.encode(), text);
              File('${out.path}/$folder-$mode-400.json')
                  .writeAsStringSync(text);
            }
          }
          expect(copy!.encode(), r.encode());
          File('${out.path}/$folder-$mode-1200.json')
              .writeAsStringSync(r.encode());
        }
      }
    },
  );
}
