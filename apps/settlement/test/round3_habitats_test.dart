import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/appearance.dart';
import 'package:roag_settlement/build_art.dart';
import 'package:roag_settlement/habitat_art.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/outdoor_animals.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'round3_habitat_fixture.dart';
import 'round2_habitats_test.dart' show until, id;

void main() {
  test('22 selected native crops are bound and loaded; old plant forms stay stable', () {
    final plan = jsonDecode(
      File('../../docs/world-builder/sprite-selections/round-03-plan.json')
          .readAsStringSync(),
    );
    final selected = (plan['sprites'] as List)
        .where((r) => r['slice'] == 'living-landscape')
        .toList();
    final frames = jsonDecode(
      File('assets/manifest.json').readAsStringSync(),
    )['frames'];
    expect(selected.length, 22);
    for (final row in selected) {
      final frame = frames[row['binding']];
      expect(frame['id'], row['id']);
      expect(frame['rect'], row['rect']);
      expect(frame['rect'].skip(2), [12, 12]);
      expect(BuildArt.habitatSprites, contains(row['binding']));
    }
    const old = {
      Place.shadeGrove: ['habitat-tree', 'habitat-poplar'],
      Place.palmGrove: ['habitat-palm-a', 'habitat-palm-b'],
      Place.meadow: [
        'habitat-grass-a',
        'habitat-grass-b',
        'habitat-grass-c',
        'habitat-clover',
      ],
      Place.reedGarden: ['habitat-leafy-shoot', 'habitat-forked-shoot'],
      Place.dryGarden: ['habitat-cactus'],
    };
    for (final entry in old.entries) {
      for (var i = 0; i < 200; i++) {
        expect(
          HabitatPlant.sprite(entry.key, 'plot-$i', 202),
          entry.value[Appearance.identityHash('202:plot-$i:plant') %
              entry.value.length],
        );
      }
    }
    for (final place in [
      Place.flowerBed,
      Place.plantNursery,
      Place.coniferGrove,
    ]) {
      expect({
        for (var i = 0; i < 200; i++) HabitatPlant.sprite(place, 'new-$i', 202),
      }, HabitatPlant.variants[place]!.toSet());
    }
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} new planting prices, Undo, relocation and exact save',
      () {
        final r = habitatTown(mode, populated: false),
            c = r.capital.colony,
            before = c.session.money;
        for (final (tool, x) in [
          (Tool.flowerBed, 2),
          (Tool.plantNursery, 3),
          (Tool.coniferGrove, 4),
        ]) {
          paint(c, tool, Cell(x, 13));
        }
        expect(
          c.session.money,
          before - (mode == PlayMode.survival ? 5500 : 0),
        );
        final key = id(c, 4, 13),
            sprite = HabitatPlant.sprite(Place.coniferGrove, key, c.world.seed);
        expect(c.session.undo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.session.redo(), isTrue);
        c.reconcile(c.session.world);
        expect(id(c, 4, 13), key);
        expect(
          c.session.relocate(
            evaluateMove(c.world, const Cell(4, 13), const Cell(8, 13)),
          ),
          isTrue,
        );
        c.reconcile(c.session.world);
        expect(id(c, 8, 13), key);
        expect(
          HabitatPlant.sprite(Place.coniferGrove, key, c.world.seed),
          sprite,
        );
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
        final cave = WorldDraft(
          '202',
          EnvironmentPreset.caverns,
          mode,
        ).createRegion().capital.colony;
        for (final tool in [
          Tool.flowerBed,
          Tool.plantNursery,
          Tool.coniferGrove,
        ]) {
          expect(cave.session.preview(tool, const Cell(2, 16)).valid, isFalse);
        }
      },
    );
    test(
      '${mode.label} new fauna require real habitats and staff; observations and exact continuation',
      () {
        final r = round3HabitatTown(mode), c = r.capital.colony;
        final pond = id(c, 8, 16),
            secondPond = id(c, 11, 18),
            sanctuary = id(c, 10, 16),
            coop = id(c, 4, 16);
        expect(c.habitatFauna(pond), isEmpty);
        expect(c.habitatFauna(sanctuary), isEmpty);
        until(
          r,
          () =>
              [
                pond,
                secondPond,
                sanctuary,
                coop,
              ].every((p) => c.workers(p) > 0) &&
              c.natureVisits > 0,
        );
        final available = {
          for (final key in c.world.places.keys) ...c.habitatFauna(key),
        };
        expect(
          available.containsAll(OutdoorAnimal.round3),
          isTrue,
          reason:
              'missing ${OutdoorAnimal.round3.where((a) => !available.contains(a)).map((a) => a.label).join(', ')}',
        );
        final identities = {
          for (final p in c.people.values)
            p.homeId: (p.name, p.bodyId, p.palette),
        };
        final poseBefore = r.encode();
        for (final entry in c.world.places.entries) {
          final approach = c.placeAccess(entry.key);
          if (approach == null) continue;
          for (final animal in c.habitatFauna(entry.key)) {
            final pose = animal.pose(
              world: c.world,
              home: entry.value,
              approach: approach,
              id: entry.key,
              clock: c.clock,
              greeting: true,
            );
            expect(pose, isNotNull);
            if ([
              OutdoorAnimal.dolphinFish,
              OutdoorAnimal.blueAquatic,
            ].contains(animal)) {
              final cell = Cell(
                (pose!.feet.dx / 12).floor(),
                (pose.feet.dy / 12).floor(),
              );
              expect(c.world.at(cell).terrain, Terrain.water);
            }
          }
        }
        expect(r.encode(), poseBefore);
        // Exercise the real completion hook at a valid venue, then reject a disconnected one.
        final visitor = c.people.values.first;
        final nursery = id(c, 8, 13);
        visitor
          ..arrived = true
          ..activity = Activity.socialising
          ..destination = nursery
          ..cell = c.placeAccess(nursery)!
          ..socialProgress = 6
          ..route.clear();
        visitor
          ..x = visitor.cell.x + .5
          ..y = visitor.cell.y + .5;
        c.completeNatureVisit(visitor);
        expect(c.natureObserved, contains('mouse'));
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
        final copy = SettlementRegion.decode(r.encode());
        r.setSpeed(1);
        copy.setSpeed(1);
        for (var i = 0; i < 200; i++) {
          r.update(.05);
          copy.update(.05);
        }
        expect(r.encode(), copy.encode());
        r.setSpeed(0);
        for (final p in c.people.values) {
          expect((p.name, p.bodyId, p.palette), identities[p.homeId]);
        }
        paint(c, Tool.remove, const Cell(1, 15));
        expect(c.habitatFauna(pond), isEmpty);
        expect(c.habitatFauna(sanctuary), isEmpty);
        final visits = c.natureVisits, earned = c.workEarned;
        r.setSpeed(1);
        for (var i = 0; i < 200; i++) {
          r.update(.05);
        }
        expect(c.natureVisits, visits);
        expect(c.workEarned, earned);
      },
    );
  }
  test(
    'winter hides warm-season visitors and disconnected plantings attract none',
    () {
      final r = round3HabitatTown(PlayMode.creative), c = r.capital.colony;
      c.climate = Climate(
        c.world.seed,
        calendar: const Calendar(initialSeason: Season.winter),
        fixedWeather: WeatherKind.snow,
      );
      expect(c.habitatFauna(id(c, 5, 16)), isEmpty);
      expect(c.habitatFauna(id(c, 8, 13)), [OutdoorAnimal.mouse]);
      expect(
        c.habitatFauna(id(c, 7, 13)),
        isNot(contains(OutdoorAnimal.lizard)),
      );
      paint(c, Tool.remove, const Cell(1, 15));
      expect(c.habitatFauna(id(c, 8, 13)), isEmpty);
    },
  );
}
