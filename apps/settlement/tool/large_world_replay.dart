// synthetic fixture replays; these checkpoints include the complete saved state.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/navigation.dart';
import 'package:roag_settlement/region.dart';

void main() {
  test('large world fixed ticks and navigation reuse', () {
    final input = Platform.environment['SETTLEMENT_FIXTURE_DIR']!;
    final output = Directory(Platform.environment['SETTLEMENT_REPLAY_OUT']!)
      ..createSync(recursive: true);
    final cases =
        (Platform.environment['SETTLEMENT_REPLAY_CASES'] ??
                'generated-600,generated-1000')
            .split(',');
    for (final name in cases) {
      final text = File('$input/$name-initial.json').readAsStringSync();
      final region = SettlementRegion.decode(text);
      expect(region.encode(), text);
      final c = region.active.colony;
      final nav = Navigation(
        c.world,
        rain: c.raining,
        weatherCost: c.weather.travel,
      );
      final goals = c.world.activePaths.take(180).toList();
      final routes = <Object?>[];
      final watch = Stopwatch()..start();
      final builds = <int>[];
      for (var pass = 0; pass < 2; pass++) {
        for (final goal in goals) {
          routes.add([
            nav.distance(c.world.arrival, goal),
            nav.route(c.world.arrival, goal)?.map((p) => [p.x, p.y]).toList(),
          ]);
        }
        builds.add(nav.fieldsBuilt);
      }
      File('${output.path}/$name-routes.json')
          .writeAsStringSync(jsonEncode(routes));
      final measurements = <String, Object>{
        'navigationUs': watch.elapsedMicroseconds,
        'fieldBuildsAfterEachPass': builds,
        'goals': goals.length,
      };
      final ticks = name == 'generated-1000' ? 100 : 200;
      region.setSpeed(1);
      watch.reset();
      for (var i = 1; i <= ticks; i++) {
        region.update(.05);
        if (i % 50 == 0) {
          File('${output.path}/$name-tick$i.json')
              .writeAsStringSync(region.encode());
          stdout.writeln('$name tick $i');
        }
      }
      measurements['replayUs'] = watch.elapsedMicroseconds;
      measurements['routeSearches'] = c.routeSearches;
      measurements['fieldsBuilt'] = c.navigation.fieldsBuilt;
      measurements['cacheHits'] = c.navigation.hits;
      measurements['expansions'] = c.navigation.expansions;
      final checkpoint = region.encode();
      final restored = SettlementRegion.decode(checkpoint);
      expect(restored.encode(), checkpoint);
      for (var i = 0; i < 20; i++) {
        region.update(.05);
        restored.update(.05);
      }
      expect(restored.encode(), region.encode());
      File('${output.path}/$name-resumed.json')
          .writeAsStringSync(region.encode());
      File('${output.path}/$name-measurements.json')
          .writeAsStringSync(jsonEncode(measurements));
      stdout.writeln('$name $measurements');
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
  if (Platform.environment['SETTLEMENT_MATURE'] == '1') {
    test('mature the existing thousand-resident growth checkpoint', () {
      final input = Platform.environment['SETTLEMENT_FIXTURE_DIR']!;
      final output = Directory(Platform.environment['SETTLEMENT_REPLAY_OUT']!)
        ..createSync(recursive: true);
      final region = SettlementRegion.decode(
        File('$input/generated-1000-initial.json').readAsStringSync(),
      )..setSpeed(1);
      final ids = region.active.colony.people.keys.toSet();
      for (var i = 1; i <= 3000; i++) {
        region.update(.05);
        if (i % 500 == 0) stdout.writeln('maturation tick $i');
      }
      final c = region.active.colony;
      expect(c.people.keys.toSet(), ids);
      expect(c.people.values.every((p) => p.arrived), isTrue);
      region.setSpeed(0);
      final text = region.encode();
      final restored = SettlementRegion.decode(text);
      expect(restored.encode(), text);
      File('${output.path}/mature-1000-initial.json').writeAsStringSync(text);
      final cases = jsonDecode(
        File('$input/cases.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final metadata = cases['generated-1000'] as Map<String, dynamic>;
      metadata['scenario'] = '1000 arrived residents, next daylight checkpoint';
      for (final key in [
        'vmTickMeanUs',
        'vmTickP95Us',
        'encodeUs',
        'decodeUs',
        'saveCharacters',
        'sampleTicks',
      ]) {
        metadata.remove(key);
      }
      metadata['continuationTicks'] = 100;
      metadata['clock'] = region.clock;
      metadata['arrived'] = c.people.values.where((p) => p.arrived).length;
      metadata['worked'] = c.people.values
          .where((p) => p.workedSeconds > 0)
          .length;
      File('${output.path}/cases.json')
          .writeAsStringSync(jsonEncode({'mature-1000': metadata}));
      region.setSpeed(1);
      restored.setSpeed(1);
      for (var i = 0; i < 100; i++) {
        region.update(.05);
        restored.update(.05);
      }
      expect(restored.encode(), region.encode());
      stdout.writeln('mature 1000 verified: $metadata');
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
