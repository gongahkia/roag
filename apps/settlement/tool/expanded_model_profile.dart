import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';

void main() {
  test('equal simulated time on expanded procedural maps', () {
    final input = Platform.environment['EXPANDED_PROFILE_OUT']!;
    final results = <Object>[];
    for (final name in ['generated-max', 'dense-initial', 'dense-max']) {
      for (var repeat = 0; repeat < 3; repeat++) {
        final text = File('$input/$name.json').readAsStringSync();
        final r = SettlementRegion.decode(text)..setSpeed(1);
        final c = r.active.colony;
        for (final phase in ['cold', 'warm']) {
          final start = r.clock, population = c.people.length;
          final fields = c.navigation.fieldsBuilt,
              evictions = c.navigation.cacheEvictions,
              expansions = c.navigation.expansions;
          final times = <int>[];
          for (var i = 0; i < 400; i++) {
            final watch = Stopwatch()..start();
            r.update(.05);
            times.add(watch.elapsedMicroseconds);
          }
          expect(r.clock - start, closeTo(20, 1e-7));
          times.sort();
          results.add({
            'name': name,
            'phase': phase,
            'repeat': repeat,
            'simulatedSeconds': r.clock - start,
            'populationStart': population,
            'populationEnd': c.people.length,
            'width': c.world.width,
            'height': c.world.height,
            'meanTickUs': times.reduce((a, b) => a + b) / times.length,
            'p95TickUs': times[380],
            'fieldsBuilt': c.navigation.fieldsBuilt - fields,
            'cacheEvictions': c.navigation.cacheEvictions - evictions,
            'cachedFields': c.navigation.cachedFields,
            'retainedFieldBytes': c.navigation.cachedFieldBytes,
            'indexedRoadNodes': c.navigation.indexedRoadNodes,
            'nodeIndexBytes': c.navigation.nodeIndexBytes,
            'logicalFieldArrayBytesAllocated':
                (c.navigation.fieldsBuilt - fields) *
                c.navigation.indexedRoadNodes *
                12,
            'expansions': c.navigation.expansions - expansions,
          });
        }
        final checkpoint = r.encode(),
            resumed = SettlementRegion.decode(r.encode());
        expect(resumed.encode(), checkpoint);
        for (var i = 0; i < 20; i++) {
          r.update(.05);
          resumed.update(.05);
        }
        expect(resumed.encode(), r.encode());
      }
    }
    File('$input/models.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(results));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
