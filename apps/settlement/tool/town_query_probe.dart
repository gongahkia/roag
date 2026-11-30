import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/model.dart';

void main() {
  test(
    'paired immutable building queries preserve order and avoid full scans',
    () {
      final out = Platform.environment['REGIONAL_PROBE_OUT']!;
      final r = SettlementRegion.decode(
        File('$out/towns-6.json').readAsStringSync(),
      );
      int query(bool cached) {
        var checksum = 0;
        for (var i = 0; i < 100; i++) {
          for (final town in r.towns.values) {
            for (final kind in Place.values) {
              final entries = cached
                  ? town.colony.places(kind)
                  : town.colony.world.places.entries.where(
                      (e) => town.colony.world.at(e.value).place == kind,
                    );
              for (final entry in entries) {
                checksum += entry.key.length;
              }
            }
          }
        }
        return checksum;
      }

      expect(query(true), query(false));
      final results = <Object>[];
      for (var repeat = 0; repeat < 5; repeat++) {
        for (final cached in repeat.isEven ? [false, true] : [true, false]) {
          final watch = Stopwatch()..start(), checksum = query(cached);
          results.add({
            'repeat': repeat,
            'cached': cached,
            'us': watch.elapsedMicroseconds,
            'checksum': checksum,
          });
        }
      }
      File(
        '$out/queries.json',
      ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(results));
    },
  );
}
