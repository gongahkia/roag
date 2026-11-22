// Compile this before an optimisation, then compare full authoritative checkpoints.
import 'dart:convert';
import 'dart:io';

import 'package:roag_settlement/region.dart';

void main(List<String> args) {
  final directory = args.isEmpty ? '/tmp/roag-goal12/fixtures' : args[0];
  final out = Directory(args.length > 1 ? args[1] : '/tmp/roag-goal12/replay')
    ..createSync(recursive: true);
  final results = <String, Object>{};
  for (final name in [
    'paid-first-discovery',
    'four-biome-trade',
    'warning-coldSnap',
    'warning-caveObstruction',
    'warning-caveBats',
    'warning-groveCat',
    'society-scale-85',
    'society-scale-250',
    'society-scale-500',
    'society-region-761',
  ]) {
    final r = SettlementRegion.decode(
      File('$directory/$name.json').readAsStringSync(),
    )..setSpeed(1);
    final samples = <int>[];
    for (var i = 0; i < 4000; i++) {
      final w = Stopwatch()..start();
      r.update(.05);
      samples.add(w.elapsedMicroseconds);
    }
    File('${out.path}/$name.json').writeAsStringSync(r.encode());
    samples.sort();
    results[name] = {
      'meanTickUs': samples.reduce((a, b) => a + b) / samples.length,
      'p95TickUs': samples[(samples.length * .95).floor()],
      'routeFields': r.towns.values.fold<int>(
        0,
        (n, t) => n + t.colony.navigation.fieldsBuilt,
      ),
      'routeQueries': r.towns.values.fold<int>(
        0,
        (n, t) => n + t.colony.navigation.searches,
      ),
      'bytes': utf8.encode(r.encode()).length,
    };
    stdout.writeln('$name: ${results[name]}');
  }
  File('${out.path}/measurements.json').writeAsStringSync(jsonEncode(results));
}
