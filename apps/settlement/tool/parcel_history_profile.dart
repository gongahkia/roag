import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';

void main() {
  test('final parcel with both undo and redo history', () {
    final input = File(Platform.environment['PARCEL_PROFILE_INPUT']!);
    final out = Directory(Platform.environment['PARCEL_PROFILE_OUT']!)
      ..createSync(recursive: true);
    final results = <Object>[];
    for (final depth in [0, LandscapeSession.historyLimit]) {
      for (var repeat = 0; repeat < 5; repeat++) {
        final region = SettlementRegion.decode(input.readAsStringSync());
        final colony = region.active.colony;
        final session = colony.session;
        session.unlimited = true;
        final target = session.world.arrival;
        final treasury = session.money;
        for (var i = 0; i < depth; i++) {
          final tool = session.world.at(target).road == RoadKind.stone
              ? Tool.path
              : Tool.stoneRoad;
          expect(session.commit(session.preview(tool, target)), isTrue);
        }
        const redoDepth = 20;
        if (depth > 0) {
          for (var i = 0; i < redoDepth; i++) {
            expect(session.undo(), isTrue);
          }
        }
        colony.reconcile(session.world);
        final watch = Stopwatch()..start();
        final purchased = region.unlockParcel(
          EnvironmentPreset.woodlands,
          direction: LandDirection.south,
        );
        watch.stop();
        expect(purchased, isTrue);
        final finalLand = session.world, save = region.encode();
        expect([finalLand.width, finalLand.height], [120, 110]);
        expect(session.money, treasury);
        if (depth > 0) {
          String? state;
          for (var i = 0; i < redoDepth; i++) {
            expect(session.redo(), isTrue);
          }
          for (var i = 0; i < depth; i++) {
            expect(session.undo(), isTrue);
            if (i == redoDepth - 1) state = session.world.encode();
          }
          expect(session.canUndo, isFalse);
          expect(state, finalLand.encode());
          for (var i = 0; i < depth; i++) {
            expect(session.redo(), isTrue);
          }
          expect(session.canRedo, isFalse);
          expect(session.world.parcels.length, finalLand.parcels.length);
          expect(session.money, treasury);
        }
        if (repeat == 0) {
          File('${out.path}/history-$depth.json').writeAsStringSync(save);
        }
        results.add({
          'history': depth,
          'repeat': repeat,
          'unlockUs': watch.elapsedMicroseconds,
        });
      }
    }
    File('${out.path}/history-timings.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(results));
  });
}
