import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';

void main() {
  test('complete snapshots across actual expanded regions', () {
    final input = Platform.environment['EXPANDED_PROFILE_OUT']!;
    final stages =
        jsonDecode(File('$input/stages.json').readAsStringSync()) as List;
    final results = <Object>[];
    for (final row in stages) {
      final text = File('$input/${row['family']}-${row['stage']}.json')
          .readAsStringSync();
      final r = SettlementRegion.decode(text);
      expect(r.encode(), text);
      for (var repeat = 0; repeat < 5; repeat++) {
        final watch = Stopwatch()..start();
        final snapshot = r.snapshot();
        final snapshotUs = watch.elapsedMicroseconds;
        watch.reset();
        String? written;
        expect(r.persist(snapshot, (s) => written = s), isTrue);
        final validateUs = watch.elapsedMicroseconds;
        expect(written, text);
        results.add({
          'family': row['family'],
          'stage': row['stage'],
          'repeat': repeat,
          'cells': row['cells'],
          'population': row['population'],
          'snapshotUs': snapshotUs,
          'validateAndWriteStubUs': validateUs,
          'totalUs': snapshotUs + validateUs,
          'characters': text.length,
        });
      }
      expect(r.encode(), text);
    }
    File('$input/snapshots.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(results));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
