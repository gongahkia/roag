import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/resident_presentation.dart';

import 'scaling_fixture.dart';

void main() {
  test('matched synthetic population detail benchmark', () {
    final results = <Object>[];
    for (final population in [85, 250, 500]) {
      final base = scalingTown(population)..adaptivePlanning = false;
      base.speed = 1;
      for (var i = 0; i < 1200; i++) {
        base.update(.05);
      }
      final checkpoint = base.encode();
      final outside = base.actors.where(
        (r) => ResidentPresentation.outside(r, base.world),
      );
      const view = Rect.fromLTRB(0, 0, 180, 120);
      for (var repeat = 0; repeat < 3; repeat++) {
        for (final culled in repeat.isEven ? [false, true] : [true, false]) {
          final presentation = ResidentPresentation();
          final watch = Stopwatch()..start();
          for (var i = 0; i < 600; i++) {
            presentation.update(
              .016,
              culled
                  ? outside.where(
                      (r) => view.contains(Offset(r.x * 12, r.y * 12)),
                    )
                  : outside,
            );
          }
          results.add({
            'component': 'presentation',
            'population': population,
            'culled': culled,
            'repeat': repeat,
            'meanUs': watch.elapsedMicroseconds / 600,
            'outsideActors': outside.length,
            'inViewActors': outside
                .where((r) => view.contains(Offset(r.x * 12, r.y * 12)))
                .length,
          });
          expect(base.encode(), checkpoint);
        }
      }
      for (var repeat = 0; repeat < 3; repeat++) {
        for (final adaptive in repeat.isEven ? [false, true] : [true, false]) {
          final c = Colony.decode(checkpoint)..adaptivePlanning = adaptive;
          final samples = <int>[];
          var maxQueue = 0;
          for (var i = 0; i < 600; i++) {
            final watch = Stopwatch()..start();
            c.update(.05);
            samples.add(watch.elapsedMicroseconds);
            if (c.planning.length > maxQueue) maxQueue = c.planning.length;
          }
          samples.sort();
          results.add({
            'component': 'model',
            'population': population,
            'adaptive': adaptive,
            'repeat': repeat,
            'meanUs': samples.reduce((a, b) => a + b) / samples.length,
            'p95Us': samples[(samples.length * .95).floor()],
            'maxUs': samples.last,
            'planningPasses': c.planningPasses,
            'planned': c.planned,
            'maxQueue': maxQueue,
            'endQueue': c.planning.length,
            'clock': c.clock,
            'workEarned': c.workEarned,
            'tradeEarned': c.tradeEarned,
          });
        }
      }
    }
    final file = File(Platform.environment['DETAIL_BENCH_OUT']!);
    file.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(results));
    stdout.writeln(
      'Wrote ${results.length} matched model samples to ${file.path}',
    );
  }, timeout: const Timeout(Duration(minutes: 10)));
}
