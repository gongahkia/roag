import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';

import 'goal08_fixture.dart' show add;

void main() {
  test(
    'maximum-size founded towns preserve complete authoritative outcomes',
    () {
      final dir = Directory(Platform.environment['REGIONAL_PROBE_OUT']!)
        ..createSync(recursive: true);
      final phase = Platform.environment['REGIONAL_PROBE_PHASE'] ?? 'before';
      final results = <Object>[];
      if (phase == 'before') {
        final r = SettlementRegion.decode(
          File('/var/tmp/roag-expanded-profile/dense-max.json')
              .readAsStringSync(),
        );
        r.setFreeBuild(true);
        r.setSpeed(0);
        for (final site in r.geography.sites.skip(1).take(5)) {
          r.discovered.add(site.id);
          expect(r.found(site.id), isTrue);
          final c = r.towns[site.id]!.colony;
          c.incidentMode = IncidentMode.peaceful;
          for (var x = 2; x < 6; x++) {
            add(c, Tool.cottage, Cell(x, 14));
          }
          for (final direction in [LandDirection.east, LandDirection.south]) {
            while (c.world.canExpand(direction)) {
              expect(r.visit(site.id), isTrue);
              expect(
                r.unlockParcel(EnvironmentPreset.plains, direction: direction),
                isTrue,
              );
            }
          }
          if (r.towns.length == 3 || r.towns.length == 6) {
            r.visit('site-01');
            final text = r.encode();
            expect(SettlementRegion.decode(text).encode(), text);
            File('${dir.path}/towns-${r.towns.length}.json')
                .writeAsStringSync(text);
          }
        }
      }
      for (final count in [3, 6]) {
        for (final creative in [false, true]) {
          final name = '$count-${creative ? 'creative' : 'survival'}';
          final r = SettlementRegion.decode(
            File('${dir.path}/towns-$count.json').readAsStringSync(),
          );
          r.setFreeBuild(creative);
          r.setSpeed(1);
          r.profile = true;
          final times = <int>[];
          for (var tick = 0; tick <= 400; tick++) {
            if (tick % 100 == 0) {
              final text = r.encode(),
                  file = '${dir.path}/$name-$tick-$phase.json';
              File(file).writeAsStringSync(text);
              if (phase != 'before') {
                expect(
                  text,
                  File('${dir.path}/$name-$tick-before.json')
                      .readAsStringSync(),
                );
              }
            }
            if (tick == 400) break;
            final watch = Stopwatch()..start();
            r.update(.05);
            times.add(watch.elapsedMicroseconds);
          }
          final watch = Stopwatch()..start(), snapshot = r.snapshot();
          expect(r.persist(snapshot, (_) {}), isTrue);
          final snapshotUs = watch.elapsedMicroseconds;
          results.add({
            'case': name,
            'towns': count,
            'active': r.activeId,
            'population': r.towns.values.fold<int>(
              0,
              (n, t) => n + t.colony.people.length,
            ),
            'backgroundPopulation': r.towns.values
                .where((t) => t.siteId != r.activeId)
                .fold<int>(0, (n, t) => n + t.colony.people.length),
            'cells': r.towns.values
                .map((t) => t.colony.world.lots.length)
                .toList(),
            'meanTickUs': times.reduce((a, b) => a + b) / times.length,
            'activeUs': r.activeModelUs,
            'backgroundUs': r.backgroundModelUs,
            'tradeUs': r.tradeUs,
            'snapshotUs': snapshotUs,
            'characters': snapshot.text.length,
          });
          final restored = SettlementRegion.decode(r.encode());
          for (var i = 0; i < 20; i++) {
            r.update(.05);
            restored.update(.05);
          }
          expect(restored.encode(), r.encode());
        }
      }
      File(
        '${dir.path}/$phase.json',
      ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(results));
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
