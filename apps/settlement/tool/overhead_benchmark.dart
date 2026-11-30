import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/hud_scene_cache.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/settlement_game.dart';

import 'scaling_fixture.dart';

void main() {
  test('matched HUD and actor-depth overhead', () {
    final results = <Object>[];
    final out = Directory(Platform.environment['OVERHEAD_OUT']!)
      ..createSync(recursive: true);
    for (final n in [85, 250, 500]) {
      final c = scalingTown(n)..speed = 1;
      for (var i = 0; i < 1200; i++) {
        c.update(.05);
      }
      final game = SettlementGame(c, (_) {}), save = c.encode();
      final expectedMood = c.mood, expectedMean = c.happinessMean;
      if (n == 500) {
        final night = SettlementRegion.decode(save)..setSpeed(1);
        while (night.clock < 130) {
          night.update(.05);
        }
        night.setSpeed(0);
        File('${out.path}/codec-input.json').writeAsStringSync(night.encode());
      }
      for (var repeat = 0; repeat < 3; repeat++) {
        for (final optimized in repeat.isEven ? [false, true] : [true, false]) {
          final cache = HudSceneCache();
          final watch = Stopwatch()..start();
          for (var i = 0; i < 100; i++) {
            final lost = optimized
                ? cache.disconnectedHomes(c.world)
                : c.world.cells
                      .where((p) => c.world.at(p).cottage != null)
                      .toList()
                      .where((p) => c.world.access(p) == null)
                      .length;
            expect(lost, 0);
            final mean = c.happinessMean;
            final mood = optimized
                ? (mean >= 70
                      ? 'Content'
                      : mean >= 45
                      ? 'Settled'
                      : 'Uneasy')
                : c.mood;
            expect(mood, expectedMood);
            expect(mean, expectedMean);
          }
          results.add({
            'component': 'HUD',
            'population': n,
            'optimized': optimized,
            'repeat': repeat,
            'meanUs': watch.elapsedMicroseconds / 100,
          });
          final people = c.allVisible.toList();
          final expected = [...people]
            ..sort(
              (a, b) => game
                  .actorPosition(a.$1)
                  .dy
                  .compareTo(game.actorPosition(b.$1).dy),
            );
          var poseReads = 0;
          double depth(int i) {
            poseReads++;
            return game.actorPosition(people[i].$1).dy;
          }

          watch.reset();
          for (var i = 0; i < 100; i++) {
            final indices = List.generate(people.length, (i) => i);
            final depths = optimized
                ? [for (var j = 0; j < people.length; j++) depth(j)]
                : <double>[];
            indices.sort(
              (a, b) => (optimized ? depths[a] : depth(a)).compareTo(
                optimized ? depths[b] : depth(b),
              ),
            );
            if (i == 0) {
              expect(
                indices.map((j) => people[j].$1.homeId),
                expected.map((e) => e.$1.homeId),
              );
            }
          }
          results.add({
            'component': 'depth-sort',
            'population': n,
            'optimized': optimized,
            'repeat': repeat,
            'meanUs': watch.elapsedMicroseconds / 100,
            'poseReadsPerFrame': poseReads / 100,
          });
          expect(c.encode(), save);
        }
      }
    }
    File('${out.path}/native.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(results));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
