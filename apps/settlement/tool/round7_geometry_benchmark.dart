import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/waterworks_test.dart' show waterTown;

void main() {
  test('time repeated real water support decisions, retaining final state', () {
    final out = Directory(Platform.environment['ROUND7_GEOMETRY_OUT']!)
          ..createSync(recursive: true),
        results = <String, Object>{};
    final initial = waterTown(PlayMode.creative);
    initial.setSpeed(1);
    for (var i = 0; i < 4000; i++) {
      initial.update(.05);
    }
    initial.setSpeed(0);
    final checkpoint = initial.encode();
    for (final enabled in [true, false]) {
      final times = <int>[];
      for (var sample = 0; sample < 6; sample++) {
        final r = SettlementRegion.decode(checkpoint),
            t = r.capital,
            c = t.colony,
            id = c.places(Place.garden).single.key;
        if (!enabled) {
          for (final p in c.places(Place.cultivatedBed).toList()) {
            c.session.world = c.session.world.replace(p.value, const Lot());
          }
          c.reconcile(c.session.world);
        }
        final watch = Stopwatch()..start();
        var total = 0.0;
        for (var i = 0; i < 100000; i++) {
          total += t.water.support(t, id, Place.garden, .001);
        }
        watch.stop();
        if (sample > 0) times.add(watch.elapsedMicroseconds);
        File('${out.path}/${enabled ? 'supplied' : 'no-bed'}-$sample.json')
            .writeAsStringSync(r.encode());
        expect(total, isNonNegative);
      }
      final sorted = [...times]..sort();
      results[enabled ? 'supplied' : 'no-bed'] = {
        'calls': 100000,
        'microseconds': times,
        'medianUs': sorted[sorted.length ~/ 2],
      };
    }
    File('${out.path}/timings.json').writeAsStringSync(jsonEncode(results));
  });
}
