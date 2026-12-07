// Times fixed simulation work independently of browser rendering and storage.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';

void main() {
  test(
    'fixed connected-region workload',
    runLoad,
    timeout: const Timeout(Duration(minutes: 4)),
  );
}

void runLoad() {
  final fixtures = Platform.environment['CONNECTED_LOAD_OUT'];
  final output = Platform.environment['CONNECTED_MODEL_OUT'];
  if (fixtures == null || output == null) {
    throw StateError('Set CONNECTED_LOAD_OUT and CONNECTED_MODEL_OUT.');
  }
  final out = Directory(output)..createSync(recursive: true);
  final report = <String, Object>{};
  for (final scenario in ['connected', 'maximum']) {
    final input = File('$fixtures/$scenario.json').readAsStringSync();
    const tickCount = 160;
    final readMs = <double>[],
        updateMs = <double>[],
        encodeMs = <double>[],
        compactMs = <double>[];
    for (var sample = -1; sample < 4; sample++) {
      final watch = Stopwatch()..start();
      final region = SettlementRegion.decode(input);
      final decoded = watch.elapsedMicroseconds;
      final start = region.clock;
      watch.reset();
      for (var step = 0; step < tickCount; step++) {
        region.update(.05);
      }
      final advanced = watch.elapsedMicroseconds;
      final elapsed = region.clock - start;
      if ((elapsed - 32).abs() > 1e-5) {
        throw StateError('Unequal simulated time');
      }
      region.encode(); // warm terrain fragments, then measure an ordinary checkpoint
      watch.reset();
      final save = region.encode();
      final portableElapsed = watch.elapsedMicroseconds;
      region.encode(compactTerrain: true);
      watch.reset();
      region.encode(compactTerrain: true);
      if (sample >= 0) {
        readMs.add(decoded / 1000);
        updateMs.add(advanced / 1000);
        encodeMs.add(portableElapsed / 1000);
        compactMs.add(watch.elapsedMicroseconds / 1000);
        if (sample == 0) {
          File('${out.path}/$scenario-checkpoint.json').writeAsStringSync(save);
        }
      }
    }
    List<double> results(List<double> samples) => samples..sort();
    report[scenario] = {
      'simulatedSeconds': 32,
      'decodeMs': results(readMs),
      'simulationMs': results(updateMs),
      'warmEncodeMs': results(encodeMs),
      'warmCompactEncodeMs': results(compactMs),
    };
  }
  final json = const JsonEncoder.withIndent('  ').convert(report);
  File('${out.path}/model.json').writeAsStringSync(json);
  stdout.writeln(json);
}
