import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/build_art.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/outdoor_animals.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'local_village_test.dart' show advanceRegion;
import 'round2_habitats_test.dart' show until;

SettlementRegion woodlandTown(PlayMode mode) {
  final r = habitatTown(mode, populated: false), c = r.capital.colony;
  var w = c.world;
  for (var x = 1; x <= 6; x++) {
    w = w.replace(
      Cell(x, 17),
      const Lot(terrain: Terrain.forest, scenery: Scenery.oak),
    );
  }
  c.session.world = w;
  c.reconcile(w);
  paint(c, Tool.cottage, const Cell(2, 14), const Cell(7, 14));
  return r;
}

void main() {
  final fixtures = <String, Object>{};
  test('fourteen frontier crops load at native scale; rooms separate props from real actors', () {
    final ledger = jsonDecode(
          File('../../docs/world-builder/sprite-selections/round-05-plan.json')
              .readAsStringSync(),
        ),
        frames = jsonDecode(
          File('assets/manifest.json').readAsStringSync(),
        )['frames'],
        rows = (ledger['sprites'] as List).where(
          (r) => r['tranche'] == 'Frontier outposts and ecology',
        );
    expect(rows, hasLength(14));
    final loaded = {...BuildArt.habitatSprites, ...InteriorPlan.sprites};
    for (final r in rows) {
      expect(frames[r['binding']]['id'], r['id']);
      expect(frames[r['binding']]['rect'], r['rect']);
      expect(loaded, contains(r['binding']));
    }
    for (final kind in [Place.foragingCamp, Place.rangerLodge]) {
      final p = InteriorPlan(InteriorKind.building, place: kind),
          cells = <Cell>{};
      expect(p.objects, hasLength(4));
      for (final o in p.objects) {
        expect(cells.add(o.cell), isTrue);
        expect(p.edge(o.cell), isFalse);
        expect(InteriorPlan.actorCells, isNot(contains(o.cell)));
      }
    }
  });
  for (final mode in PlayMode.values) {
    for (final tool in [Tool.foragingCamp, Tool.rangerLodge]) {
      test(
        '${mode.label} ${tool.label} needs real woodland, access and actual work',
        () {
          final r = woodlandTown(mode),
              t = r.capital,
              c = t.colony,
              money = c.session.money;
          paint(c, tool, const Cell(2, 16));
          final id = c.world.at(const Cell(2, 16)).placeId!,
              good = tool == Tool.foragingCamp
                  ? TradeGood.provisions
                  : TradeGood.materials;
          expect(
            c.session.money,
            money -
                (mode == PlayMode.survival
                    ? (tool == Tool.foragingCamp ? 12000 : 18000)
                    : 0),
          );
          expect(c.workSourceAvailable(id), isTrue);
          expect(c.habitatFauna(id), isEmpty);
          until(
            r,
            () =>
                c.workers(id) > 0 &&
                t.produced[good]! > 0 &&
                c.habitatFauna(id).isNotEmpty,
          );
          expect(c.workEarned, greaterThan(0));
          expect(c.habitatFauna(id), hasLength(2));
          final native = c.habitatFauna(id).first;
          for (var i = 0; i < 160; i++) {
            final p = native.pose(
              world: c.world,
              home: const Cell(2, 16),
              approach: c.placeAccess(id)!,
              id: id,
              clock: i * .1,
            );
            if (p != null) {
              final cell = Cell(
                (p.feet.dx / 12).floor(),
                (p.feet.dy / 12).floor(),
              );
              expect(c.world.contains(cell), isTrue);
              expect(c.world.at(cell).path, isTrue);
            }
          }
          final save = r.encode(), copy = SettlementRegion.decode(save);
          expect(copy.encode(), save);
          r.setSpeed(1);
          copy.setSpeed(1);
          for (var i = 0; i < 300; i++) {
            r.update(.05);
            copy.update(.05);
          }
          expect(r.encode(), copy.encode());
          r.setSpeed(0);
          final earned = c.workEarned,
              stock = Map.of(t.stock),
              produced = Map.of(t.produced),
              clock = c.clock;
          expect(
            c.session.relocate(
              evaluateMove(c.world, const Cell(2, 16), const Cell(5, 16)),
            ),
            isTrue,
          );
          c.reconcile(c.session.world);
          expect(c.session.undo(), isTrue);
          c.reconcile(c.session.world);
          expect(c.session.redo(), isTrue);
          c.reconcile(c.session.world);
          expect(c.clock, clock);
          expect(c.workEarned, earned);
          expect(t.stock, stock);
          expect(t.produced, produced);
          paint(c, Tool.remove, const Cell(1, 15));
          advanceRegion(r, 10);
          expect(c.habitatFauna(id), isEmpty);
          expect(c.workEarned, earned);
          expect(t.stock, stock);
          expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
        },
      );
    }
    test('${mode.label} frontier fixture', () {
      final r = woodlandTown(mode);
      final build = r.encode();
      expect(SettlementRegion.decode(build).encode(), build);
      fixtures[mode.label] = {'build': build};
      paint(r.capital.colony, Tool.foragingCamp, const Cell(2, 16));
      paint(r.capital.colony, Tool.rangerLodge, const Cell(5, 16));
      until(
        r,
        () =>
            r.capital.colony.workers(
                  r.capital.colony.world.at(const Cell(2, 16)).placeId!,
                ) >
                0 &&
            r.capital.colony.workers(
                  r.capital.colony.world.at(const Cell(5, 16)).placeId!,
                ) >
                0 &&
            r.capital.produced[TradeGood.provisions]! > 0 &&
            r.capital.produced[TradeGood.materials]! > 0,
      );
      (fixtures[mode.label] as Map<String, Object>)['active'] = r.encode();
    });
  }
  test('all eight identity-stable visitors are reachable without RNG or saved actors', () {
    final seen = <OutdoorAnimal>{};
    for (final kind in [Place.foragingCamp, Place.rangerLodge]) {
      for (var i = 1; i <= 100; i++) {
        final id = '${kind.name}-$i',
            a = OutdoorAnimal.forOutpost(kind, 202, id);
        expect(a, hasLength(2));
        expect(a.toSet(), hasLength(2));
        expect(a, OutdoorAnimal.forOutpost(kind, 202, id));
        seen.addAll(a);
      }
    }
    expect(seen, OutdoorAnimal.frontier.toSet());
    expect(OutdoorAnimal.forOutpost(Place.garden, 202, 'garden-1'), isEmpty);
  });
  test(
    'insufficient woodland and winter/covered/night conditions hold wildlife',
    () {
      final r = woodlandTown(PlayMode.creative), c = r.capital.colony;
      paint(c, Tool.rangerLodge, const Cell(2, 16));
      final id = c.world.at(const Cell(2, 16)).placeId!;
      until(r, () => c.workers(id) > 0 && c.habitatFauna(id).isNotEmpty);
      final climate = c.climate, clock = c.clock;
      c.climate = Climate(
        c.world.seed,
        calendar: const Calendar(initialSeason: Season.winter),
        fixedWeather: WeatherKind.clear,
      );
      expect(c.habitatFauna(id), isEmpty);
      c.climate = Climate(
        c.world.seed,
        calendar: const Calendar(initialSeason: Season.summer),
        fixedWeather: WeatherKind.rain,
      );
      expect(c.habitatFauna(id), isEmpty);
      c.climate = climate;
      c.clock = Rules.day - 1;
      expect(c.phase, 'Night');
      expect(c.habitatFauna(id), isEmpty);
      c.clock = clock;
      expect(c.habitatFauna(id), hasLength(2));
      for (var x = 1; x <= 6; x++) {
        paint(c, Tool.clear, Cell(x, 17));
      }
      expect(c.workSourceAvailable(id), isFalse);
      expect(c.habitatFauna(id), isEmpty);
      final earned = c.workEarned;
      advanceRegion(r, 10);
      expect(c.workEarned, earned);
    },
  );
  test('actual nearby nature visits record and restore frontier observations', () {
    final r = woodlandTown(PlayMode.creative), c = r.capital.colony;
    paint(c, Tool.foragingCamp, const Cell(2, 16));
    paint(c, Tool.meadow, const Cell(3, 16));
    r.setSpeed(1);
    for (
      var i = 0;
      i < 14000 && !c.natureObserved.any((s) => s.startsWith('frontier-'));
      i++
    ) {
      r.update(.05);
    }
    r.setSpeed(0);
    expect(
      c.natureObserved.any((s) => s.startsWith('frontier-')),
      isTrue,
      reason:
          'clock ${c.clock}, visits ${c.natureVisits}, observed ${c.natureObserved}',
    );
    expect(c.natureVisits, greaterThan(0));
    final save = r.encode(), copy = SettlementRegion.decode(save);
    expect(copy.encode(), save);
    r.setSpeed(1);
    copy.setSpeed(1);
    for (var i = 0; i < 300; i++) {
      r.update(.05);
      copy.update(.05);
    }
    expect(copy.encode(), r.encode());
  });
  tearDownAll(() {
    final out = Platform.environment['ROUND5_FRONTIER_OUT'];
    if (out != null) {
      Directory(out).createSync(recursive: true);
      File('$out/fixtures.json').writeAsStringSync(jsonEncode(fixtures));
    }
  });
}
