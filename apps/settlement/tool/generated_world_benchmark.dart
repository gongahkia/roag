import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/colony_test.dart' show ordinaryClimate;

void main() {
  test('benchmark real residents on generated expanded terrain', () {
    final out = Directory(Platform.environment['GENERATED_BENCH_OUT']!)
      ..createSync(recursive: true);
    final caseFile = File('${out.path}/cases.json');
    final cases = caseFile.existsSync()
        ? jsonDecode(caseFile.readAsStringSync()) as Map<String, dynamic>
        : <String, dynamic>{};
    for (final population in [50, 150, 300, 600, 1000]) {
      if (cases.containsKey('generated-$population')) continue;
      final parent = File('${out.path}/generated-600-initial.json');
      final growing = population == 1000 && parent.existsSync();
      final region = growing
          ? SettlementRegion.decode(parent.readAsStringSync())
          : WorldDraft(
              '202',
              EnvironmentPreset.plains,
              PlayMode.creative,
            ).createRegion();
      if (growing) {
        region.setSpeed(1);
        while (region.clock + 1e-9 < 200) {
          region.update(.05);
        }
        region.setSpeed(0);
      }
      final c = ordinaryClimate(region.active.colony);
      final foundation = File('${out.path}/foundation.json');
      void place(Tool tool, Cell cell) {
        c.session.beginStroke(tool, cell);
        expect(c.session.finishStroke(), isTrue);
      }

      if (growing) {
        expect(c.people.length, 600);
      } else if (foundation.existsSync()) {
        c.session.world = Landscape.decode(foundation.readAsStringSync());
        c.reconcile(c.session.world);
      } else {
        for (final side in [
          LandDirection.east,
          LandDirection.east,
          LandDirection.south,
          LandDirection.south,
        ]) {
          final old = c.world,
              parcel = old.adjoining(side, EnvironmentPreset.plains);
          expect(
            c.session.purchaseParcel(
              old,
              parcel,
              ParcelTerrain.generate(old, parcel.biome, direction: side),
              0,
            ),
            isTrue,
          );
          c.reconcile(c.session.world);
        }
        final roads = Queue<Cell>()..add(c.session.world.arrival);
        final visited = <Cell>{};
        while (roads.isNotEmpty) {
          final cell = roads.removeFirst();
          if (!c.session.world.contains(cell) ||
              !visited.add(cell) ||
              !(cell.y % 3 == 0 || cell.x % 6 == 0)) {
            continue;
          }
          final lot = c.session.world.at(cell);
          if ([Terrain.water, Terrain.rock].contains(lot.terrain)) continue;
          if (lot.terrain == Terrain.forest ||
              lot.terrain == Terrain.marsh ||
              lot.scenery == Scenery.oak) {
            place(Tool.clear, cell);
          }
          if (!c.session.world.at(cell).path) place(Tool.path, cell);
          roads.addAll(cell.neighbours);
        }
        foundation.writeAsStringSync(c.session.world.encode());
      }
      final originalTerrain = c.session.world.toJson();
      final available = c.session.world.cells
          .where(
            (p) =>
                !c.session.world.occupied(p) &&
                c.session.world.access(p) != null &&
                ![
                  Terrain.water,
                  Terrain.rock,
                ].contains(c.session.world.at(p).terrain),
          )
          .toList();
      final newHomes = population - c.people.length;
      final serviceCount = (population / 5).ceil() - c.world.places.length;
      expect(available.length, greaterThanOrEqualTo(newHomes + serviceCount));
      final sites = [
        for (var i = 0; i < newHomes + serviceCount; i++)
          available[(i * available.length / (newHomes + serviceCount)).floor()],
      ];
      stdout.writeln('$population authoring ${sites.length} new placements');
      for (var i = 0; i < sites.length; i++) {
        final cell = sites[i], lot = c.session.world.at(cell);
        if (lot.terrain == Terrain.forest ||
            lot.terrain == Terrain.marsh ||
            lot.scenery == Scenery.oak) {
          place(Tool.clear, cell);
        }
        place(
          i < newHomes
              ? Tool.cottage
              : [
                  Tool.garden,
                  Tool.workshop,
                  Tool.green,
                  Tool.market,
                ][(i - newHomes) % 4],
          cell,
        );
      }
      c.reconcile(c.session.world);
      stdout.writeln('$population construction ready, advancing simulation');
      region.setSpeed(1);
      // capture growth before the arrival wave; mature cases have 120s warmup.
      for (var i = 0; i < (growing ? 0 : 2400); i++) {
        region.update(.05);
        if (i % 600 == 599) stdout.writeln('$population clock ${region.clock}');
      }
      region.setSpeed(0);
      expect(c.people.length, population);
      final text = region.encode();
      expect(SettlementRegion.decode(text).encode(), text);
      File('${out.path}/generated-$population-initial.json')
          .writeAsStringSync(text);
      File('${out.path}/generated-$population-terrain.json')
          .writeAsStringSync(jsonEncode(originalTerrain));
      final samples = <int>[];
      final sampleTicks = growing ? 5 : 200;
      final continuationTicks = growing ? 5 : 100;
      region.setSpeed(1);
      for (var i = 0; i < sampleTicks; i++) {
        final watch = Stopwatch()..start();
        region.update(.05);
        samples.add(watch.elapsedMicroseconds);
      }
      samples.sort();
      final encodedAt = Stopwatch()..start(), checkpoint = region.encode();
      final encodeUs = encodedAt.elapsedMicroseconds;
      final decodedAt = Stopwatch()..start(),
          resumed = SettlementRegion.decode(checkpoint);
      final decodeUs = decodedAt.elapsedMicroseconds;
      for (var i = 0; i < continuationTicks; i++) {
        region.update(.05);
        resumed.update(.05);
      }
      expect(resumed.encode(), region.encode());
      cases['generated-$population'] = {
        'scenario': growing ? '600 settled plus 400 new arrivals' : 'settled',
        'clock': jsonDecode(text)['clock'],
        'sampleTicks': sampleTicks,
        'continuationTicks': continuationTicks,
        'seed': '202',
        'mode': 'Creative',
        'towns': [
          {
            'site': 'site-00',
            'residents': population,
            'size': [c.world.width, c.world.height],
          },
        ],
        'villages': 0,
        'size': [c.world.width, c.world.height],
        'parcels': 4,
        'residents': population,
        'arrived': c.people.values.where((p) => p.arrived).length,
        'worked': c.people.values.where((p) => p.workedSeconds > 0).length,
        'buildings': c.world.places.length,
        'roads': c.world.activePaths.length,
        'vmTickMeanUs': samples.reduce((a, b) => a + b) / samples.length,
        'vmTickP95Us': samples[(samples.length * .95).floor()],
        'encodeUs': encodeUs,
        'decodeUs': decodeUs,
        'saveCharacters': text.length,
        'exactContinuation': true,
      };
      File('${out.path}/cases.json').writeAsStringSync(jsonEncode(cases));
      stdout.writeln(cases['generated-$population']);
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
  test('prepare daylight checkpoints', () {
    final out = Directory(Platform.environment['GENERATED_BENCH_OUT']!);
    final file = File('${out.path}/cases.json');
    final cases = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    for (final name in cases.keys) {
      final selected = Platform.environment['GENERATED_DAYLIGHT_CASES'];
      if (selected != null && !selected.split(',').contains(name)) continue;
      final input = File('${out.path}/$name-initial.json');
      final region = SettlementRegion.decode(input.readAsStringSync())
        ..setSpeed(1);
      while (region.clock + 1e-9 < 200) {
        region.update(.05);
      }
      region.setSpeed(0);
      input.writeAsStringSync(region.encode());
      final c = region.active.colony,
          entry = cases[name] as Map<String, dynamic>;
      entry['towns'] = [
        {
          'site': 'site-00',
          'residents': c.people.length,
          'size': [c.world.width, c.world.height],
        },
      ];
      entry['sampleTicks'] = entry['sampleTicks'] as int? ?? 200;
      entry['continuationTicks'] = entry['continuationTicks'] as int? ?? 100;
      entry['clock'] = region.clock;
      entry['arrived'] = c.people.values.where((p) => p.arrived).length;
      entry['worked'] = c.people.values
          .where((p) => p.workedSeconds > 0)
          .length;
      final samples = <int>[];
      final sampleTicks = entry['sampleTicks'] as int? ?? 200;
      final continuationTicks = entry['continuationTicks'] as int? ?? 100;
      region.setSpeed(1);
      for (var i = 0; i < sampleTicks; i++) {
        final watch = Stopwatch()..start();
        region.update(.05);
        samples.add(watch.elapsedMicroseconds);
      }
      samples.sort();
      entry['vmTickMeanUs'] = samples.reduce((a, b) => a + b) / samples.length;
      entry['vmTickP95Us'] = samples[(samples.length * .95).floor()];
      final watch = Stopwatch()..start(), text = region.encode();
      entry['encodeUs'] = watch.elapsedMicroseconds;
      watch.reset();
      final restored = SettlementRegion.decode(text);
      entry['decodeUs'] = watch.elapsedMicroseconds;
      entry['saveCharacters'] = input.lengthSync();
      for (var i = 0; i < continuationTicks; i++) {
        region.update(.05);
        restored.update(.05);
      }
      expect(restored.encode(), region.encode());
      file.writeAsStringSync(jsonEncode(cases));
      stdout.writeln('$name daylight verified');
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
